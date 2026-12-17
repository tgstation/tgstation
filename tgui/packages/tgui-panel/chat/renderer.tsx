/**
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

import { flushSync } from 'react-dom';
import { createRoot } from 'react-dom/client';
import { createLogger } from 'tgui/logging';
import { reportUncaughtError } from 'tgui/stack';
import { Tooltip } from 'tgui-core/components';
import { EventEmitter } from 'tgui-core/events';
import { classes } from 'tgui-core/react';
import { GenomePreview } from '../../tgui/interfaces/DnaConsole/DnaConsoleSequencer';
import { store } from '../events/store';
import { scrollTrackingAtom } from './atom';
import {
  COMBINE_MAX_MESSAGES,
  COMBINE_MAX_TIME_WINDOW,
  IMAGE_RETRY_DELAY,
  IMAGE_RETRY_LIMIT,
  IMAGE_RETRY_MESSAGE_AGE,
  MAX_PERSISTED_MESSAGES,
  MAX_VISIBLE_MESSAGES,
  MESSAGE_PRUNE_INTERVAL,
  MESSAGE_TYPE_INTERNAL,
  MESSAGE_TYPE_UNKNOWN,
  MESSAGE_TYPES,
} from './constants';
import { canPageAcceptType, createMessage, isSameMessage } from './model';
import { highlightNode, linkifyNode } from './replaceInTextNode';

const logger = createLogger('chatRenderer');

// We consider this as the smallest possible scroll offset
// that is still trackable.
const SCROLL_TRACKING_TOLERANCE = 24;

// List of injectable component names to the actual type
export const TGUI_CHAT_COMPONENTS = {
  Tooltip,
  GenomePreview,
};

// List of injectable attibute names mapped to their proper prop
// We need this because attibutes don't support lowercase names
export const TGUI_CHAT_ATTRIBUTES_TO_PROPS = {
  position: 'position',
  content: 'content',
  mutation_sequence: 'mutation_sequence',
  mutation_name: 'mutation_name',
};

function createHighlightNode(text, color) {
  const node = document.createElement('span');
  node.className = 'Chat__highlight';
  node.setAttribute('style', `--highlight-color:${color}`);
  node.textContent = text;
  return node;
}

function createMessageNode() {
  const node = document.createElement('div');
  node.className = 'ChatMessage';
  return node;
}

function createReconnectedNode() {
  const node = document.createElement('div');
  node.className = 'Chat__reconnected';
  return node;
}

function handleImageError(e) {
  setTimeout(() => {
    /** @type {HTMLImageElement} */
    const node = e.target;
    if (!node) {
      return;
    }
    const attempts = parseInt(node.getAttribute('data-reload-n'), 10) || 0;
    if (attempts >= IMAGE_RETRY_LIMIT) {
      logger.error(`failed to load an image after ${attempts} attempts`);
      return;
    }
    const src = node.src;
    node.src = null;
    node.src = `${src}#${attempts}`;
    node.setAttribute('data-reload-n', attempts + 1);
  }, IMAGE_RETRY_DELAY);
}

/**
 * Assigns a "times-repeated" badge to the message.
 */
function updateMessageBadge(message) {
  const { node, times } = message;
  if (!node || !times) {
    // Nothing to update
    return;
  }
  const foundBadge = node.querySelector('.Chat__badge');
  const badge = foundBadge || document.createElement('div');
  badge.textContent = times;
  badge.className = classes(['Chat__badge', 'Chat__badge--animate']);
  requestAnimationFrame(() => {
    badge.className = 'Chat__badge';
  });
  if (!foundBadge) {
    node.appendChild(badge);
  }
}

/**
 * Highlight chat sounds - Cooldown check + play sound for client.
 */
const HIGHLIGHT_SOUND_COOLDOWN_SECONDS = 3;
let lastHighlightSoundAt = 0;

function playHighlightSound(soundFile: string, volume: number) {
  const now = Date.now();
  if (now - lastHighlightSoundAt < HIGHLIGHT_SOUND_COOLDOWN_SECONDS * 1000) {
    return;
  }

  lastHighlightSoundAt = now;
  Byond.command(`.sound '${soundFile}' volume=${Math.round(volume * 100)}`);
}

const RADIO_CHANNEL_LABEL = /^\[[^\]]+\]\s*/;

// Check if a text node is a radio channel name, e.g. "[Radio] ".
function isRadioChannelName(node: Text): boolean {
  const text = node.textContent || '';
  const match = RADIO_CHANNEL_LABEL.exec(text);
  return Boolean(
    node.parentElement?.classList.contains('name') &&
      match &&
      match[0].length === text.length,
  );
}

// Split the radio channel label from the name node so that it can be highlighted separately. (used to avoid highlighting radio channel names)
function splitRadioChannelLabel(root: HTMLElement): void {
  const nameNodes = root.querySelectorAll('.name');
  for (let i = 0; i < nameNodes.length; i++) {
    const firstChild = nameNodes[i].firstChild;
    if (firstChild?.nodeType !== Node.TEXT_NODE) {
      continue;
    }
    const text = firstChild.textContent || '';
    const match = RADIO_CHANNEL_LABEL.exec(text);
    if (match && match[0].length < text.length) {
      (firstChild as Text).splitText(match[0].length);
    }
  }
}

// Check if a message is a self-action message, such as "You put on your helmet.", we don't want to highlight it as, it's you doing the action.
function isSelfActionMessage(text: string): boolean {
  return /^\s*You\b/.test(text);
}

class ChatRenderer {
  loaded: boolean;
  rootNode: HTMLElement | null;
  queue: Array<any>;
  messages: Array<any>;
  visibleMessages: Array<any>;
  page: any;
  events: EventEmitter;
  scrollNode: HTMLElement | null;
  scrollTracking: boolean;
  lastScrollHeight: number;
  lastOffsetHeight: number;
  resizeObserver: ResizeObserver;
  highlightParsers: Array<any> | null;
  currentJob: string | null;
  currentCharacter: string | null;
  handleScroll: () => void;

  constructor() {
    this.loaded = false;
    this.rootNode = null;
    this.queue = [];
    this.messages = [];
    this.visibleMessages = [];
    this.page = null;
    this.events = new EventEmitter();
    // Scroll handler

    this.scrollNode = null;
    this.currentJob = null;
    this.currentCharacter = null;
    this.scrollTracking = true;
    this.lastScrollHeight = 0;
    this.lastOffsetHeight = 0;
    this.resizeObserver = new ResizeObserver(() => {
      const node = this.scrollNode;
      if (!node) {
        return;
      }
      this.lastOffsetHeight = node.offsetHeight;
      if (this.scrollTracking) {
        this.scrollToBottom();
      }
    });
    this.handleScroll = () => {
      const node = this.scrollNode;
      if (!node) {
        return;
      }
      // pane got resized (music player popping in, etc) and the observer hasn't re-pinned us yet,
      // so we're "far from the bottom" for no reason and would turn tracking off
      if (node.offsetHeight !== this.lastOffsetHeight) {
        return;
      }
      const height = node.scrollHeight;
      const bottom = node.scrollTop + node.offsetHeight;
      const scrollTracking =
        Math.abs(height - bottom) < SCROLL_TRACKING_TOLERANCE ||
        this.lastScrollHeight === 0;
      if (scrollTracking !== this.scrollTracking) {
        this.scrollTracking = scrollTracking;
        store.set(scrollTrackingAtom, scrollTracking);
        logger.debug('tracking', this.scrollTracking);
      }
    };
    // Periodic message pruning
    setInterval(() => this.pruneMessages(), MESSAGE_PRUNE_INTERVAL);
  }

  isReady() {
    return this.loaded && this.rootNode && this.page;
  }

  mount(node) {
    // Mount existing root node on top of the new node
    if (this.rootNode) {
      node.appendChild(this.rootNode);
    }
    // Initialize the root node
    else {
      this.rootNode = node;
    }
    // Find scrollable parent
    this.scrollNode = document.getElementById('chat-pane');
    this.scrollNode?.addEventListener('scroll', this.handleScroll);
    if (this.scrollNode) {
      this.resizeObserver.observe(this.scrollNode);
    }
    // messages grow after landing (icons loading, xN badges)
    this.resizeObserver.observe(this.rootNode!);
    setTimeout(() => {
      this.scrollToBottom();
    });
    // Flush the queue
    this.tryFlushQueue();
  }

  onStateLoaded() {
    this.loaded = true;
    this.tryFlushQueue();
  }

  tryFlushQueue() {
    if (this.isReady() && this.queue.length > 0) {
      this.processBatch(this.queue, {
        suppressHighlightSound: true,
      });
      this.queue = [];
    }
  }

  assignStyle(style = {}) {
    for (const key of Object.keys(style)) {
      this.rootNode!.style.setProperty(key, style[key]);
    }
  }

  setJob(title) {
    this.currentJob =
      typeof title === 'string' && title ? title.trim().toLowerCase() : null;
  }

  setCharacter(name) {
    this.currentCharacter =
      typeof name === 'string' && name ? name.trim().toLowerCase() : null;
  }

  matchesFilters(parser) {
    if (
      parser.jobs?.length &&
      !(this.currentJob && parser.jobs.includes(this.currentJob))
    ) {
      return false;
    }
    if (
      parser.characters?.length &&
      !(
        this.currentCharacter &&
        parser.characters.includes(this.currentCharacter)
      )
    ) {
      return false;
    }
    return true;
  }

  setHighlight(highlightSettings, highlightSettingById) {
    this.highlightParsers = null;
    if (!highlightSettings) {
      return;
    }
    highlightSettings.forEach((id) => {
      const setting = highlightSettingById[id];
      const text = setting.highlightText;
      const highlightColor = setting.highlightColor;
      const highlightWholeMessage = setting.highlightWholeMessage;
      const matchWord = setting.matchWord;
      const matchCase = setting.matchCase;
      const enabled = setting.enabled;
      const playSound = Boolean(setting.playSound);
      const soundFile =
        setting.soundFile || 'sound/misc/highlight_sounds/Beep.ogg';
      const soundVolume = Number(setting.soundVolume ?? 0.5);
      const jobs = String(setting.jobFilter || '')
        .split(',')
        .map((str) => str.trim().toLowerCase())
        .filter(Boolean);
      const characters = (
        Array.isArray(setting.characterFilter) ? setting.characterFilter : []
      ).map((str) => String(str).trim().toLowerCase());
      const regexEscapeCharacters = /[.*+?^${}()|[\]\\/]/g;
      const lines = String(text)
        .split(',')
        .map((str) => str.trim())
        // Must be longer than one character
        .filter((str) => str.length > 1);
      let highlightWords;
      let highlightRegex;
      // Nothing to match, reset highlighting
      if (lines.length === 0) {
        return;
      }
      const regexExpressions: string[] = [];
      // Organize each highlight entry into regex expressions and words
      for (let line of lines) {
        // Regex expression syntax is /[exp]/
        if (line.charAt(0) === '/' && line.charAt(line.length - 1) === '/') {
          const expr = line.substring(1, line.length - 1);
          // Check if this is more than one character
          if (/^(\[.*\]|\\.|.)$/.test(expr)) {
            continue;
          }
          regexExpressions.push(expr);
        } else {
          // Lazy init
          if (!highlightWords) {
            highlightWords = [];
          }
          // We're not going to let regex characters fuck up our RegEx operation.
          line = line.replace(regexEscapeCharacters, '\\$&');

          highlightWords.push(line);
        }
      }
      const regexStr = regexExpressions.join('|');
      const flags = `g${matchCase ? '' : 'i'}`;
      // We wrap this in a try-catch to ensure that broken regex doesn't break
      // the entire chat.
      try {
        // setting regex overrides matchword
        if (regexStr) {
          const plainWords = highlightWords
            ? `|${highlightWords.join('|')}`
            : '';
          highlightRegex = new RegExp(`(${regexStr}${plainWords})`, flags);
        } else {
          const words = `(${highlightWords.join('|')})`;
          // not \b, it only knows ascii letters - "José" or a term ending in "?" would never count as a whole word
          const wordCharacter = '[\\p{L}\\p{N}_]';
          const pattern = matchWord
            ? `(?<!${wordCharacter})${words}(?!${wordCharacter})`
            : words;
          highlightRegex = new RegExp(pattern, `${flags}u`);
        }
      } catch {
        // We just reset it if it's invalid.
        highlightRegex = null;
      }
      // Lazy init
      if (!this.highlightParsers) {
        this.highlightParsers = [];
      }
      this.highlightParsers.push({
        enabled,
        highlightRegex,
        highlightColor,
        highlightWholeMessage,
        playSound,
        soundFile,
        soundVolume,
        jobs,
        characters,
      });
    });
  }

  scrollToBottom() {
    // scrollHeight is always bigger than scrollTop and is
    // automatically clamped to the valid range.
    this.scrollNode!.scrollTop = this.scrollNode!.scrollHeight;
  }

  changePage(page) {
    if (!this.isReady()) {
      this.page = page;
      this.tryFlushQueue();
      return;
    }
    this.page = page;
    // Fast clear of the root node
    this.rootNode!.textContent = '';
    this.visibleMessages = [];
    // Re-add message nodes
    const fragment = document.createDocumentFragment();
    let node;
    for (const message of this.messages) {
      if (canPageAcceptType(page, message.type)) {
        node = message.node;
        fragment.appendChild(node);
        this.visibleMessages.push(message);
      }
    }
    if (node) {
      this.rootNode!.appendChild(fragment);
    }
    // empty pages fire no scroll event
    this.scrollToBottom();
    this.handleScroll();
  }

  getCombinableMessage(predicate) {
    const now = Date.now();
    const len = this.visibleMessages.length;
    const from = len - 1;
    const to = Math.max(0, len - COMBINE_MAX_MESSAGES);
    for (let i = from; i >= to; i--) {
      const message = this.visibleMessages[i];

      const matches =
        // Is not an internal message
        !message.type.startsWith(MESSAGE_TYPE_INTERNAL) &&
        // Text payload must fully match
        isSameMessage(message, predicate) &&
        // Must land within the specified time window
        now < message.createdAt + COMBINE_MAX_TIME_WINDOW;
      if (matches) {
        return message;
      }
    }
    return null;
  }

  processBatch(
    batch,
    options: {
      prepend?: boolean;
      notifyListeners?: boolean;
      suppressHighlightSound?: boolean;
    } = {},
  ) {
    const {
      prepend,
      notifyListeners = true,
      suppressHighlightSound = false,
    } = options;
    const now = Date.now();
    // Queue up messages until chat is ready
    if (!this.isReady()) {
      if (prepend) {
        this.queue = [...batch, ...this.queue];
      } else {
        this.queue = [...this.queue, ...batch];
      }
      return;
    }
    // Store last scroll position
    if (this.scrollNode) {
      this.lastScrollHeight = this.scrollNode.scrollHeight;
    }
    // Insert messages
    const fragment = document.createDocumentFragment();
    const countByType = {};
    let node;
    for (const payload of batch) {
      const message = createMessage(payload);
      // Combine messages
      const combinable = this.getCombinableMessage(message);
      if (combinable) {
        combinable.times = (combinable.times || 1) + 1;
        updateMessageBadge(combinable);
        continue;
      }
      // Reuse message node
      if (message.node) {
        node = message.node;
      }
      // Reconnected
      else if (message.type === 'internal/reconnected') {
        node = createReconnectedNode();
      }
      // Create message node
      else {
        node = createMessageNode();
        // Payload is plain text
        if (message.text) {
          node.textContent = message.text;
        }
        // Payload is HTML
        else if (message.html) {
          node.innerHTML = message.html;
        } else {
          logger.error('Error: message is missing text payload', message);
        }
        // Get all nodes in this message that want to be rendered like jsx
        const nodes = node.querySelectorAll('[data-component]');
        for (let i = 0; i < nodes.length; i++) {
          const childNode = nodes[i];
          const targetName = childNode.getAttribute('data-component');
          // Let's pull out the attibute info we need
          const outputProps = {};
          for (let j = 0; j < childNode.attributes.length; j++) {
            const attribute = childNode.attributes[j];

            let working_value = attribute.nodeValue;
            // We can't do the "if it has no value it's truthy" trick
            // Because getAttribute returns "", not null. Hate IE
            if (working_value === '$true') {
              working_value = true;
            } else if (working_value === '$false') {
              working_value = false;
            } else if (!Number.isNaN(Number(working_value))) {
              const parsed_float = parseFloat(working_value);
              if (!Number.isNaN(parsed_float)) {
                working_value = parsed_float;
              }
            }

            let canon_name = attribute.nodeName.replace('data-', '');
            // html attributes don't support upper case chars, so we need to map
            canon_name = TGUI_CHAT_ATTRIBUTES_TO_PROPS[canon_name];
            outputProps[canon_name] = working_value;
          }
          const oldHtml = { __html: childNode.innerHTML };
          const Element = TGUI_CHAT_COMPONENTS[targetName];
          if (!Element) {
            logger.error(
              `Error: unknown chat component "${targetName}" in message`,
              message,
            );
            childNode.removeAttribute('data-component');
            continue;
          }

          while (childNode.firstChild) {
            childNode.removeChild(childNode.firstChild);
          }

          const reactRoot = createRoot(childNode, {
            onUncaughtError: reportUncaughtError,
          });

          // `flushSync()` because of a chat scroll issue where whether or not
          // the line wraps was being decided before the name loaded
          flushSync(() => {
            reactRoot.render(
              <Element {...outputProps}>
                <span dangerouslySetInnerHTML={oldHtml} />
              </Element>,
            );
          });
        }

        // Highlight text
        if (!message.avoidHighlighting && this.highlightParsers) {
          splitRadioChannelLabel(node);
          let messageHighlighted = false;
          this.highlightParsers
            .filter((parser) => parser.enabled && this.matchesFilters(parser))
            .forEach((parser) => {
              const highlighted = highlightNode(
                node,
                parser.highlightRegex,
                (text) => createHighlightNode(text, parser.highlightColor),
                (textNode) => !isRadioChannelName(textNode), // Exclude radio channel names from highlighting
              );
              if (highlighted && parser.highlightWholeMessage) {
                node.className += ' ChatMessage--highlighted';
                node.style.setProperty(
                  '--highlight-color',
                  parser.highlightColor,
                );
              }
              // Highlight sounds - Plays a sound once per message if enabled, will not play if the text was prased. (aka when relogging or reapplying chat).
              if (highlighted && parser.playSound && !messageHighlighted) {
                messageHighlighted = true;
                if (
                  !suppressHighlightSound &&
                  !isSelfActionMessage(node.textContent || '')
                ) {
                  playHighlightSound(
                    parser.soundFile,
                    parser.soundVolume ?? 0.5,
                  );
                }
              }
            });
        }
        // Linkify text
        const linkifyNodes = node.querySelectorAll('.linkify');
        for (let i = 0; i < linkifyNodes.length; ++i) {
          linkifyNode(linkifyNodes[i]);
        }
        // Assign an image error handler
        if (now < message.createdAt + IMAGE_RETRY_MESSAGE_AGE) {
          const imgNodes = node.querySelectorAll('img');
          for (let i = 0; i < imgNodes.length; i++) {
            const imgNode = imgNodes[i];
            imgNode.addEventListener('error', handleImageError);
          }
        }
      }
      // Store the node in the message
      message.node = node;
      // Query all possible selectors to find out the message type
      if (!message.type) {
        const typeDef = MESSAGE_TYPES.find(
          (typeDef) => typeDef.selector && node.querySelector(typeDef.selector),
        );
        message.type = typeDef?.type || MESSAGE_TYPE_UNKNOWN;
      }
      updateMessageBadge(message);
      if (!countByType[message.type]) {
        countByType[message.type] = 0;
      }
      countByType[message.type] += 1;
      // TODO: Detect duplicates
      this.messages.push(message);
      if (canPageAcceptType(this.page, message.type)) {
        fragment.appendChild(node);
        this.visibleMessages.push(message);
      }
    }
    if (node) {
      const firstChild = this.rootNode!.childNodes[0];
      if (prepend && firstChild) {
        this.rootNode!.insertBefore(fragment, firstChild);
      } else {
        this.rootNode!.appendChild(fragment);
      }
      if (this.scrollTracking) {
        // has to happen RIGHT NOW, don't use a timeout or it fucks up with big messages
        this.scrollToBottom();
      }
    }
    // Notify listeners that we have processed the batch
    if (notifyListeners) {
      this.events.emit('batchProcessed', countByType);
    }
  }

  pruneMessages() {
    if (!this.isReady()) {
      return;
    }
    // Delay pruning because user is currently interacting
    // with chat history
    if (!this.scrollTracking) {
      logger.debug('pruning delayed');
      return;
    }
    // Visible messages
    {
      const messages = this.visibleMessages;
      const fromIndex = Math.max(0, messages.length - MAX_VISIBLE_MESSAGES);
      if (fromIndex > 0) {
        this.visibleMessages = messages.slice(fromIndex);
        for (let i = 0; i < fromIndex; i++) {
          const message = messages[i];
          this.rootNode!.removeChild(message.node);
          // Mark this message as pruned
          message.node = 'pruned';
        }
        // Remove pruned messages from the message array

        this.messages = this.messages.filter(
          (message) => message.node !== 'pruned',
        );
        logger.log(`pruned ${fromIndex} visible messages`);
      }
    }
    // All messages
    {
      const fromIndex = Math.max(
        0,
        this.messages.length - MAX_PERSISTED_MESSAGES,
      );
      if (fromIndex > 0) {
        this.messages = this.messages.slice(fromIndex);
        logger.log(`pruned ${fromIndex} stored messages`);
      }
    }
  }

  rebuildChat() {
    if (!this.isReady()) {
      return;
    }
    // Make a copy of messages
    const fromIndex = Math.max(
      0,
      this.messages.length - MAX_PERSISTED_MESSAGES,
    );
    const messages = this.messages.slice(fromIndex);
    // Remove existing nodes
    for (const message of messages) {
      message.node = undefined;
    }
    // Fast clear of the root node
    this.rootNode!.textContent = '';
    this.messages = [];
    this.visibleMessages = [];
    // Repopulate the chat log
    this.processBatch(messages, {
      notifyListeners: false,
      suppressHighlightSound: true,
    });
  }

  /**
   * @clearChat
   * @copyright 2023
   * @author Cheffie
   * @link https://github.com/CheffieGithub
   * @license MIT
   */
  clearChat() {
    const messages = this.visibleMessages;
    this.visibleMessages = [];
    for (let i = 0; i < messages.length; i++) {
      const message = messages[i];
      this.rootNode!.removeChild(message.node);
      // Mark this message as pruned
      message.node = 'pruned';
    }
    // Remove pruned messages from the message array
    this.messages = this.messages.filter(
      (message) => message.node !== 'pruned',
    );
    // no scroll event if we were already at the top
    this.handleScroll();
    logger.log(`Cleared chat`);
  }

  saveToDisk() {
    // Compile currently loaded stylesheets as CSS text
    let cssText = '';
    const styleSheets = document.styleSheets;
    for (let i = 0; i < styleSheets.length; i++) {
      const cssRules = styleSheets[i].cssRules;
      for (let i = 0; i < cssRules.length; i++) {
        const rule = cssRules[i];
        if (rule && typeof rule.cssText === 'string') {
          cssText += `${rule.cssText}\n`;
        }
      }
    }
    cssText += 'body, html { background-color: #141414 }\n';
    // Compile chat log as HTML text
    let messagesHtml = '';
    for (const message of this.visibleMessages) {
      if (message.node) {
        messagesHtml += `${message.node.outerHTML}\n`;
      }
    }
    // Create a page

    const pageHtml =
      '<!doctype html>\n' +
      '<html>\n' +
      '<head>\n' +
      '<title>SS13 Chat Log</title>\n' +
      '<style>\n' +
      cssText +
      '</style>\n' +
      '</head>\n' +
      '<body>\n' +
      '<div class="Chat">\n' +
      messagesHtml +
      '</div>\n' +
      '</body>\n' +
      '</html>\n';
    // Create and send a nice blob
    const blob = new Blob([pageHtml], { type: 'text/plain' });
    const timestamp = new Date()
      .toISOString()
      .substring(0, 19)
      .replace(/[-:]/g, '')
      .replace('T', '-');
    Byond.saveBlob(blob, `ss13-chatlog-${timestamp}.html`, '.html');
  }
}

// Make chat renderer global so that we can continue using the same
// instance after hot code replacement.
if (!window.__chatRenderer__) {
  window.__chatRenderer__ = new ChatRenderer();
}

export const chatRenderer: ChatRenderer = window.__chatRenderer__;
