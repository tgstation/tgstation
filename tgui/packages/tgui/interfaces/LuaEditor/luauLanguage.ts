import { completeFromList } from '@codemirror/autocomplete';
import { StreamLanguage, type StringStream } from '@codemirror/language';

type LuauState = {
  longBracketLevel: number | null;
  longBracketType: 'comment' | 'string' | null;
  inInterpString: boolean;
  interpBraceDepth: number;
  afterDot: boolean;
  afterExport: boolean;
  expectType: boolean;
  inIfExpr: boolean;
  indentDepth: number;
};

const KEYWORDS = new Set([
  'and',
  'break',
  'continue',
  'do',
  'else',
  'elseif',
  'end',
  'export',
  'for',
  'function',
  'if',
  'in',
  'local',
  'not',
  'or',
  'repeat',
  'return',
  'then',
  'type',
  'typeof',
  'until',
  'while',
]);

const ATOMS = new Set(['false', 'nil', 'true']);

const BUILTINS = new Set([
  '_G',
  '_VERSION',
  '_exec',
  '_state_id',
  'assert',
  'bit32',
  'buffer',
  'coroutine',
  'damage',
  'debug',
  'dir',
  'dm',
  'error',
  'getmetatable',
  'ipairs',
  'is_true',
  'list',
  'loadstring',
  'math',
  'next',
  'os',
  'package',
  'pairs',
  'pcall',
  'pointer',
  'print',
  'rawequal',
  'rawget',
  'rawlen',
  'rawset',
  'require',
  'select',
  'self',
  'setmetatable',
  'stat',
  'string',
  'table',
  'table_hash',
  'time',
  'tonumber',
  'tostring',
  'unpack',
  'utf8',
  'vector',
  'warn',
  'xpcall',
]);

const TYPES = new Set([
  'ByondList',
  'ByondObject',
  'ByondPointer',
  'any',
  'boolean',
  'buffer',
  'never',
  'number',
  'string',
  'table',
  'thread',
  'unknown',
  'userdata',
]);

const BLOCK_OPENERS = new Set(['do', 'function', 'repeat', 'then']);
const BLOCK_CLOSERS = new Set(['elseif', 'end', 'until']);
const INDENT_CLOSERS = /^\s*(?:else|elseif|end|until|[)}])/;

function readLongBracket(stream: StringStream, state: LuauState): string {
  const closing = `]${'='.repeat(state.longBracketLevel ?? 0)}]`;
  const idx = stream.string.indexOf(closing, stream.pos);
  const token = state.longBracketType ?? 'string';
  if (idx === -1) {
    stream.skipToEnd();
    return token;
  }
  stream.pos = idx + closing.length;
  state.longBracketLevel = null;
  state.longBracketType = null;
  return token;
}

function matchLongBracketStart(stream: StringStream): number | null {
  const match = stream.match(/^\[(=*)\[/);
  if (!match || typeof match === 'boolean') {
    return null;
  }
  return match[1].length;
}

function readQuotedString(stream: StringStream, quote: string): string {
  while (!stream.eol()) {
    const ch = stream.next();
    if (ch === '\\') {
      stream.next();
    } else if (ch === quote) {
      break;
    }
  }
  return 'string';
}

function readInterpString(stream: StringStream, state: LuauState): string {
  while (!stream.eol()) {
    const ch = stream.next();
    if (ch === '\\') {
      if (stream.eol()) {
        return 'string';
      }
      stream.next();
    } else if (ch === '`') {
      state.inInterpString = false;
      return 'string';
    } else if (ch === '{') {
      stream.backUp(1);
      return 'string';
    }
  }
  state.inInterpString = false;
  return 'string';
}

function resetTokenFlags(state: LuauState) {
  state.afterDot = false;
  state.afterExport = false;
  state.expectType = false;
}

export const luauLanguage = StreamLanguage.define<LuauState>({
  name: 'luau',
  startState(): LuauState {
    return {
      longBracketLevel: null,
      longBracketType: null,
      inInterpString: false,
      interpBraceDepth: 0,
      afterDot: false,
      afterExport: false,
      expectType: false,
      inIfExpr: false,
      indentDepth: 0,
    };
  },
  token(stream: StringStream, state: LuauState): string | null {
    if (state.longBracketLevel !== null) {
      return readLongBracket(stream, state);
    }

    if (state.inInterpString && state.interpBraceDepth === 0) {
      if (stream.peek() === '{') {
        stream.next();
        state.interpBraceDepth = 1;
        return 'string.special';
      }
      return readInterpString(stream, state);
    }

    if (stream.eatSpace()) {
      return null;
    }

    if (state.inInterpString && state.interpBraceDepth > 0) {
      if (stream.peek() === '{') {
        stream.next();
        state.interpBraceDepth += 1;
        return 'punctuation';
      }
      if (stream.peek() === '}') {
        stream.next();
        state.interpBraceDepth -= 1;
        return state.interpBraceDepth === 0 ? 'string.special' : 'punctuation';
      }
    }

    if (stream.match('--')) {
      resetTokenFlags(state);
      const level = matchLongBracketStart(stream);
      if (level !== null) {
        state.longBracketLevel = level;
        state.longBracketType = 'comment';
        return readLongBracket(stream, state);
      }
      stream.skipToEnd();
      return 'comment';
    }

    if (stream.match(/^@[A-Za-z_]\w*/)) {
      resetTokenFlags(state);
      return 'annotation';
    }

    const ch = stream.peek();
    if (ch === '"' || ch === "'") {
      resetTokenFlags(state);
      stream.next();
      return readQuotedString(stream, ch);
    }

    if (ch === '`') {
      resetTokenFlags(state);
      stream.next();
      state.inInterpString = true;
      state.interpBraceDepth = 0;
      return readInterpString(stream, state);
    }

    if (ch === '[') {
      const level = matchLongBracketStart(stream);
      if (level !== null) {
        resetTokenFlags(state);
        state.longBracketLevel = level;
        state.longBracketType = 'string';
        return readLongBracket(stream, state);
      }
    }

    if (
      stream.match(/^0[xX][0-9a-fA-F_]+/) ||
      stream.match(/^0[bB][01_]+/) ||
      stream.match(/^(?:\d[\d_]*(?:\.[\d_]*)?|\.\d[\d_]*)(?:[eE][+-]?[\d_]+)?/)
    ) {
      resetTokenFlags(state);
      return 'number';
    }

    if (stream.match(/^(?:::|->)/)) {
      resetTokenFlags(state);
      state.expectType = true;
      return 'operator';
    }

    if (
      stream.match(/^(?:\.\.=|\.\.\.|\.\.|\/\/=|\/\/|==|~=|<=|>=|[+\-*/%^]=)/)
    ) {
      resetTokenFlags(state);
      return 'operator';
    }

    if (ch === '.' || ch === ':') {
      stream.next();
      const isTypeColon = ch === ':' && stream.peek() === ' ';
      state.afterDot = !isTypeColon;
      state.afterExport = false;
      state.expectType = isTypeColon;
      return 'punctuation';
    }

    if (stream.match(/^[+\-*/%^#<>=]/)) {
      resetTokenFlags(state);
      return 'operator';
    }

    if (stream.match(/^[A-Za-z_]\w*/)) {
      const word = stream.current();
      const wasAfterDot = state.afterDot;
      const wasAfterExport = state.afterExport;
      const wasExpectType = state.expectType;
      const atLineStart = stream.start === stream.indentation();
      resetTokenFlags(state);

      const nextNonSpace = stream.string
        .slice(stream.pos)
        .match(/^\s*(.)/)?.[1];
      const isCall =
        nextNonSpace === '(' ||
        nextNonSpace === '{' ||
        nextNonSpace === '"' ||
        nextNonSpace === "'";

      if (!wasAfterDot) {
        if (word === 'export' && atLineStart && !isCall) {
          state.afterExport = true;
          return 'keyword';
        }
        if (word === 'type' && (atLineStart || wasAfterExport) && !isCall) {
          state.expectType = true;
          return 'keyword';
        }
        if (word === 'continue' && !isCall) {
          return 'keyword';
        }
        if (
          KEYWORDS.has(word) &&
          word !== 'type' &&
          word !== 'export' &&
          word !== 'continue'
        ) {
          if (word === 'if') {
            state.inIfExpr = !atLineStart;
          } else if (word === 'else' && state.inIfExpr) {
            state.inIfExpr = false;
          } else if (word === 'end') {
            state.inIfExpr = false;
            state.indentDepth = Math.max(0, state.indentDepth - 1);
          } else if (BLOCK_OPENERS.has(word)) {
            if (word !== 'then' || !state.inIfExpr) {
              state.indentDepth += 1;
            }
          } else if (BLOCK_CLOSERS.has(word)) {
            if (word !== 'elseif' || !state.inIfExpr) {
              state.indentDepth = Math.max(0, state.indentDepth - 1);
            }
          }
          return 'keyword';
        }
        if (ATOMS.has(word)) {
          return 'atom';
        }
        if (wasExpectType || (TYPES.has(word) && !BUILTINS.has(word))) {
          return 'typeName';
        }
      }

      if (isCall) {
        return 'variableName.function';
      }
      if (wasAfterDot) {
        return word === word.toUpperCase() ? 'atom' : 'propertyName';
      }
      if (BUILTINS.has(word)) {
        return 'variableName.standard';
      }
      return 'variableName.definition';
    }

    const consumed = stream.next();
    if (consumed === '(' || consumed === '{') {
      state.indentDepth += 1;
    } else if (consumed === ')' || consumed === '}') {
      state.indentDepth = Math.max(0, state.indentDepth - 1);
    }
    resetTokenFlags(state);
    return 'punctuation';
  },
  indent(state: LuauState, textAfter: string, context): number | null {
    if (state.longBracketLevel !== null) {
      return null;
    }
    const closing = INDENT_CLOSERS.test(textAfter) ? 1 : 0;
    return Math.max(0, state.indentDepth - closing) * context.unit;
  },
  languageData: {
    commentTokens: { line: '--', block: { open: '--[[', close: ']]' } },
    closeBrackets: { brackets: ['(', '[', '{', '"', "'", '`'] },
    wordChars: '_',
    autocomplete: completeFromList([
      ...[...KEYWORDS].map((label) => ({ label, type: 'keyword' })),
      ...[...ATOMS].map((label) => ({ label, type: 'keyword' })),
      ...[...TYPES].map((label) => ({ label, type: 'type' })),
    ]),
  },
});
