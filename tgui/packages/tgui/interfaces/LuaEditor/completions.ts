// im sorry for this ~Lucy
import type {
  Completion,
  CompletionContext,
  CompletionResult,
} from '@codemirror/autocomplete';
import { hoverTooltip, type Tooltip } from '@codemirror/view';
import { fetchRetry } from 'tgui-core/http';

import { resolveAsset } from '../../assets';

type Entry = Completion & { fullOnly?: boolean };

type LuaDefinitionsPayload = {
  definitions: string[];
  modules: string[];
};

type LuaCompletions = {
  globals: Entry[];
  members: Record<string, Entry[]>;
  modules: Completion[];
};

function parseDoc(rawDocs: string): string {
  return rawDocs
    .split('\n')
    .map((line) => line.replace(/^[ \t]*---\s?/, '').trim())
    .filter(Boolean)
    .join('\n');
}

function parseDluau(source: string, out: LuaCompletions) {
  const declPattern =
    /((?:^---[^\n]*\n)*)^declare\s+(?:(function)\s+)?([A-Za-z_]\w*)(?:\s*:\s*\{([\s\S]*?)^\}|([^\n]+))/gm;

  for (const match of source.matchAll(declPattern)) {
    const [, rawDocs, isFunc, name, body, rest] = match;
    const info = parseDoc(rawDocs);
    const fullOnly = /omitted in isolated states/i.test(info);

    if (body !== undefined) {
      out.globals.push({
        label: name,
        type: 'namespace',
        info: info || undefined,
        fullOnly,
      });
      out.members[name] ??= [];
      const members = out.members[name];
      const memberPattern =
        /((?:^[ \t]*---[^\n]*\n)*)^[ \t]*([A-Za-z_]\w*)\s*:\s*([^,\n]+),?/gm;
      for (const m of body.matchAll(memberPattern)) {
        const [, mDocs, mName, mType] = m;
        const mInfo = parseDoc(mDocs);
        const type = mType.includes('->')
          ? mType.startsWith('(self:')
            ? 'method'
            : 'function'
          : mName === mName.toUpperCase()
            ? 'constant'
            : 'property';
        members.push({
          label: mName,
          type,
          detail: mType.trim(),
          info: mInfo || undefined,
          fullOnly,
        });
      }
      continue;
    }

    out.globals.push({
      label: name,
      type: isFunc ? 'function' : 'variable',
      detail: rest.replace(/^:\s*/, '').trim(),
      info: info || undefined,
      fullOnly,
    });
  }
}

export function parseLuaDefinitions(
  payload: LuaDefinitionsPayload,
): LuaCompletions {
  const out: LuaCompletions = {
    globals: [],
    members: {},
    modules: (payload.modules ?? []).map((label) => ({
      label,
      type: 'module',
    })),
  };
  for (const source of payload.definitions ?? []) {
    parseDluau(source, out);
  }
  return out;
}

let cachedCompletions: LuaCompletions = {
  globals: [],
  members: {},
  modules: [],
};
let loadStarted = false;

export function ensureLuaCompletions() {
  if (loadStarted) {
    return;
  }
  loadStarted = true;
  fetchRetry(resolveAsset('lua_definitions.json'))
    .then((response) => response.json() as Promise<LuaDefinitionsPayload>)
    .then((payload) => {
      cachedCompletions = parseLuaDefinitions(payload);
    })
    .catch(() => {
      loadStarted = false;
    });
}

export function createDreamluauCompletionSource(
  isolated: boolean,
  getExtraGlobals?: () => Completion[],
) {
  return (context: CompletionContext): CompletionResult | null => {
    if (!isolated) {
      const requireMatch = context.matchBefore(/require\s*\(\s*["'][\w]*$/);
      if (requireMatch) {
        const quoteIdx = Math.max(
          requireMatch.text.lastIndexOf('"'),
          requireMatch.text.lastIndexOf("'"),
        );
        return {
          from: requireMatch.from + quoteIdx + 1,
          options: cachedCompletions.modules,
          validFor: /^[\w]*$/,
        };
      }
    }

    const memberMatch = context.matchBefore(/\b([A-Za-z_]\w*)[.:](\w*)$/);
    if (memberMatch) {
      const dotIdx = Math.max(
        memberMatch.text.lastIndexOf('.'),
        memberMatch.text.lastIndexOf(':'),
      );
      const owner = memberMatch.text.slice(0, dotIdx);
      const options = cachedCompletions.members[owner]?.filter(
        (item) => !isolated || !item.fullOnly,
      );
      if (options?.length) {
        return {
          from: memberMatch.from + dotIdx + 1,
          options,
          validFor: /^\w*$/,
        };
      }
      return null;
    }

    const word = context.matchBefore(/\b[A-Za-z_]\w*$/);
    if (!word && !context.explicit) {
      return null;
    }

    const baseOptions = cachedCompletions.globals.filter(
      (item) => !isolated || !item.fullOnly,
    );
    const extra = getExtraGlobals?.() ?? [];
    const options = extra.length
      ? [
          ...baseOptions,
          ...extra.filter(
            (item) => !baseOptions.some((base) => base.label === item.label),
          ),
        ]
      : baseOptions;

    return {
      from: word ? word.from : context.pos,
      options,
      validFor: /^\w*$/,
    };
  };
}

export function createDreamluauHoverTooltip(isolated: boolean) {
  return hoverTooltip((view, pos): Tooltip | null => {
    const line = view.state.doc.lineAt(pos);
    const offset = pos - line.from;
    const text = line.text;

    if (!/[A-Za-z0-9_]/.test(text[offset] ?? '')) {
      return null;
    }

    let start = offset;
    while (start > 0 && /[A-Za-z0-9_]/.test(text[start - 1])) {
      start -= 1;
    }
    let end = offset;
    while (end < text.length && /[A-Za-z0-9_]/.test(text[end])) {
      end += 1;
    }

    const word = text.slice(start, end);
    const before = text.slice(0, start);
    const ownerMatch = before.match(/\b([A-Za-z_]\w*)[.:]$/);

    let entry: Entry | undefined;
    let title = word;
    if (ownerMatch) {
      const owner = ownerMatch[1];
      entry = cachedCompletions.members[owner]?.find(
        (item) => item.label === word && (!isolated || !item.fullOnly),
      );
      if (entry) {
        const sep = entry.type === 'method' ? ':' : '.';
        title = `${owner}${sep}${entry.label}`;
      }
    } else {
      entry = cachedCompletions.globals.find(
        (item) => item.label === word && (!isolated || !item.fullOnly),
      );
    }

    if (!entry) {
      return null;
    }

    const detail = entry.detail;
    const info = typeof entry.info === 'string' ? entry.info : undefined;

    return {
      pos: line.from + start,
      end: line.from + end,
      above: true,
      create() {
        const dom = document.createElement('div');
        dom.className = 'LuaCodeEditor__tooltip';

        const sig = document.createElement('div');
        sig.className = 'LuaCodeEditor__tooltipSig';
        sig.textContent = detail
          ? entry.type === 'function' || entry.type === 'method'
            ? `${title}${detail.startsWith('(') ? detail : `: ${detail}`}`
            : `${title}: ${detail}`
          : title;
        dom.appendChild(sig);

        if (info) {
          const doc = document.createElement('div');
          doc.className = 'LuaCodeEditor__tooltipDoc';
          doc.textContent = info;
          dom.appendChild(doc);
        }

        return { dom };
      },
    };
  });
}
