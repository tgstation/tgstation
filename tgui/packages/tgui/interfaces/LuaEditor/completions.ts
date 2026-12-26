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
  types: Record<string, Entry[]>;
  typeNames: Entry[];
  modules: Completion[];
};

function parseDoc(rawDocs: string): string {
  return rawDocs
    .split('\n')
    .map((line) => line.replace(/^[ \t]*--+\s?/, '').trim())
    .filter(Boolean)
    .join('\n');
}

function stripLuauAttrs(text: string): string {
  return text.replace(/^(?:@(?:\[[^\]]*\]|[A-Za-z_]\w*)\s+)+/, '').trim();
}

function upsertGlobal(globals: Entry[], entry: Entry) {
  const idx = globals.findIndex((item) => item.label === entry.label);
  if (idx >= 0) {
    globals[idx] = entry;
  } else {
    globals.push(entry);
  }
}

function parseMembers(body: string, fullOnly: boolean): Entry[] {
  const members: Entry[] = [];
  const memberPattern =
    /((?:^[ \t]*--+[^\n]*\n)*)^[ \t]*(?:read\s+)?([A-Za-z_]\w*)\s*:\s*([^\n]+)/gm;
  for (const m of body.matchAll(memberPattern)) {
    const [, mDocs, mName, rawType] = m;
    const mType = stripLuauAttrs(rawType.replace(/,\s*$/, '').trim());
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
      detail: mType,
      info: mInfo || undefined,
      fullOnly,
    });
  }
  return members;
}

function parseDluau(source: string, out: LuaCompletions) {
  const normalized = source.replace(/\r\n/g, '\n');

  const typePattern =
    /((?:^--+[^\n]*\n)*)^(?:export\s+)?type\s+([A-Za-z_]\w*)\s*=\s*\{\n([\s\S]*?)^\}/gm;

  for (const match of normalized.matchAll(typePattern)) {
    const [, rawDocs, name, body] = match;
    const info = parseDoc(rawDocs);
    const fullOnly = /omitted in isolated states/i.test(info);
    out.types[name] = parseMembers(body, fullOnly);
    upsertGlobal(out.typeNames, {
      label: name,
      type: 'type',
      info: info || undefined,
      fullOnly,
    });
  }

  const externTypePattern =
    /((?:^--+[^\n]*\n)*)^declare\s+extern\s+type\s+([A-Za-z_]\w*)\s+with\n([\s\S]*?)^end\b/gm;

  for (const match of normalized.matchAll(externTypePattern)) {
    const [, rawDocs, name, body] = match;
    const info = parseDoc(rawDocs);
    const fullOnly = /omitted in isolated states/i.test(info);
    out.types[name] = parseMembers(body, fullOnly);
    upsertGlobal(out.typeNames, {
      label: name,
      type: 'type',
      info: info || undefined,
      fullOnly,
    });
  }

  const declPattern =
    /((?:^--+[^\n]*\n)*)^(?:@(?:\[[^\]]*\]|[A-Za-z_]\w*)\s+)*declare\s+(?:(function)\s+)?([A-Za-z_]\w*)(?:\s*:\s*\{\n([\s\S]*?)^\}|([^\n]+))/gm;

  for (const match of normalized.matchAll(declPattern)) {
    const [, rawDocs, isFunc, name, body, rest] = match;
    if (!isFunc && name === 'extern') {
      continue;
    }
    const info = parseDoc(rawDocs);
    const fullOnly =
      /omitted in isolated states/i.test(info) || name === 'require';

    if (body !== undefined) {
      upsertGlobal(out.globals, {
        label: name,
        type: 'namespace',
        info: info || undefined,
        fullOnly,
      });
      out.members[name] ??= [];
      out.members[name].push(...parseMembers(body, fullOnly));
      continue;
    }

    upsertGlobal(out.globals, {
      label: name,
      type: isFunc ? 'function' : 'variable',
      detail: stripLuauAttrs(rest.replace(/^:\s*/, '').trim()),
      info: info || undefined,
      fullOnly,
    });
  }
}

function resolveAnnotatedType(
  docText: string,
  owner: string,
  types: Record<string, Entry[]>,
): string | null {
  const pattern = new RegExp(
    `(?:^|[^.\\w])${owner}\\s*:\\s*([A-Za-z_]\\w*)(?!\\s*\\()`,
    'gm',
  );
  let found: string | null = null;
  for (const m of docText.matchAll(pattern)) {
    if (types[m[1]]) {
      found = m[1];
    }
  }
  return found;
}

export function parseLuaDefinitions(
  payload: LuaDefinitionsPayload,
): LuaCompletions {
  const out: LuaCompletions = {
    globals: [],
    members: {},
    types: {},
    typeNames: [],
    modules: (payload.modules ?? []).map((label) => ({
      label,
      type: 'module',
    })),
  };
  const ordered = [...(payload.definitions ?? [])].sort((a, b) => {
    const aStd = a.startsWith("-- Luau's standard library") ? 0 : 1;
    const bStd = b.startsWith("-- Luau's standard library") ? 0 : 1;
    return aStd - bStd;
  });
  for (const source of ordered) {
    parseDluau(source, out);
  }
  return out;
}

let cachedCompletions: LuaCompletions = {
  globals: [],
  members: {},
  types: {},
  typeNames: [],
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

    const typeAnnotMatch = context.matchBefore(/:\s+(\w*)$/);
    if (typeAnnotMatch) {
      const options = cachedCompletions.typeNames.filter(
        (item) => !isolated || !item.fullOnly,
      );
      if (options.length) {
        const prefixLen = typeAnnotMatch.text.match(/\w*$/)?.[0].length ?? 0;
        return {
          from: typeAnnotMatch.to - prefixLen,
          options,
          validFor: /^\w*$/,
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
      let rawOptions = cachedCompletions.members[owner];
      if (!rawOptions) {
        const typeName = resolveAnnotatedType(
          context.state.sliceDoc(0, memberMatch.from),
          owner,
          cachedCompletions.types,
        );
        if (typeName) {
          rawOptions = cachedCompletions.types[typeName];
        }
      }
      const options = rawOptions?.filter((item) => !isolated || !item.fullOnly);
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
      let memberList = cachedCompletions.members[owner];
      let displayOwner = owner;
      if (!memberList) {
        const typeName = resolveAnnotatedType(
          view.state.sliceDoc(0, line.from + start),
          owner,
          cachedCompletions.types,
        );
        if (typeName) {
          memberList = cachedCompletions.types[typeName];
          displayOwner = typeName;
        }
      }
      entry = memberList?.find(
        (item) => item.label === word && (!isolated || !item.fullOnly),
      );
      if (entry) {
        const sep = entry.type === 'method' ? ':' : '.';
        title = `${displayOwner}${sep}${entry.label}`;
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
