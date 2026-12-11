import type { Completion } from '@codemirror/autocomplete';
import { indentWithTab } from '@codemirror/commands';
import { lintGutter, setDiagnostics } from '@codemirror/lint';
import { EditorState, Prec } from '@codemirror/state';
import { oneDark } from '@codemirror/theme-one-dark';
import { EditorView, keymap } from '@codemirror/view';
import { basicSetup } from 'codemirror';
import { type DragEvent, useEffect, useRef } from 'react';
import { releaseHeldKeys } from 'tgui-core/hotkeys';

import {
  createDreamluauCompletionSource,
  createDreamluauHoverTooltip,
  ensureLuaCompletions,
} from './completions';
import { luauLanguage } from './luauLanguage';

type LuaCodeEditorProps = {
  value: string;
  onChange?: (value: string) => void;
  onDrop?: (event: DragEvent<HTMLDivElement>) => void;
  onRun?: () => void;
  onSave?: () => void;
  readOnly?: boolean;
  isolated?: boolean;
  errorMessage?: string;
  stateGlobals?: Completion[];
};

function parseLuauError(
  errorText: string,
): { line: number; message: string } | null {
  const lines = errorText.split('\n');
  const firstLine = (lines[0] ?? '')
    .replace(/^(?:runtime|syntax) error:\s*/i, '')
    .trim();
  const match = errorText.match(
    /(?:\[string "input"\]|(?<![A-Za-z0-9_])input):(\d+)(?::\s*(.*))?/,
  );
  if (!match) {
    return null;
  }
  const line = Number.parseInt(match[1], 10);
  if (Number.isNaN(line) || line < 1) {
    return null;
  }
  const onFirstLine = lines[0]?.includes(match[0]);
  const inlineMsg = match[2]?.trim();
  const message = onFirstLine && inlineMsg ? inlineMsg : firstLine || errorText;
  return { line, message };
}

const editorTheme = EditorView.theme({
  '&': {
    height: '100%',
    fontSize: '1rem',
    fontFamily: 'Consolas, monospace',
  },
  '.cm-scroller': {
    overflow: 'auto',
    fontFamily: 'Consolas, monospace',
  },
});

function isModifierOnlyKey(key: string): boolean {
  return key === 'Alt' || key === 'Control' || key === 'Shift';
}

const blockByondHotkeys = EditorView.domEventHandlers({
  keydown(event) {
    if (!isModifierOnlyKey(event.key)) {
      event.stopPropagation();
    }
  },
  keyup(event) {
    if (!isModifierOnlyKey(event.key)) {
      event.stopPropagation();
    }
  },
  focus() {
    releaseHeldKeys();
  },
});

export const LuaCodeEditor = (props: LuaCodeEditorProps) => {
  const {
    value,
    onChange,
    onDrop,
    onRun,
    onSave,
    readOnly = false,
    isolated = false,
    errorMessage,
    stateGlobals,
  } = props;
  const containerRef = useRef<HTMLDivElement>(null);
  const viewRef = useRef<EditorView | null>(null);
  const onChangeRef = useRef(onChange);
  onChangeRef.current = onChange;
  const onRunRef = useRef(onRun);
  onRunRef.current = onRun;
  const onSaveRef = useRef(onSave);
  onSaveRef.current = onSave;
  const stateGlobalsRef = useRef<Completion[]>(stateGlobals ?? []);
  stateGlobalsRef.current = stateGlobals ?? [];

  useEffect(() => {
    ensureLuaCompletions();
  }, []);

  useEffect(() => {
    const parent = containerRef.current;
    if (!parent) {
      return;
    }

    const extensions = [
      basicSetup,
      luauLanguage,
      oneDark,
      editorTheme,
      blockByondHotkeys,
      createDreamluauHoverTooltip(isolated),
      EditorState.tabSize.of(4),
    ];

    if (readOnly) {
      extensions.push(
        EditorState.readOnly.of(true),
        EditorView.editable.of(false),
      );
    } else {
      extensions.push(
        lintGutter(),
        luauLanguage.data.of({
          autocomplete: createDreamluauCompletionSource(
            isolated,
            () => stateGlobalsRef.current,
          ),
        }),
        Prec.highest(
          keymap.of([
            {
              key: 'Mod-Enter',
              run() {
                if (!onRunRef.current) {
                  return false;
                }
                onRunRef.current();
                return true;
              },
            },
            {
              key: 'Mod-s',
              run() {
                if (!onSaveRef.current) {
                  return false;
                }
                onSaveRef.current();
                return true;
              },
            },
          ]),
        ),
        keymap.of([indentWithTab]),
        EditorView.updateListener.of((update) => {
          if (update.docChanged) {
            onChangeRef.current?.(update.state.doc.toString());
          }
        }),
      );
    }

    const view = new EditorView({
      parent,
      state: EditorState.create({
        doc: value,
        extensions,
      }),
    });
    viewRef.current = view;

    return () => {
      view.destroy();
      viewRef.current = null;
    };
  }, [readOnly, isolated]);

  useEffect(() => {
    const view = viewRef.current;
    if (!view) {
      return;
    }
    const current = view.state.doc.toString();
    if (value !== current) {
      view.dispatch({
        changes: { from: 0, to: current.length, insert: value },
      });
    }
  }, [value]);

  useEffect(() => {
    const view = viewRef.current;
    if (!view || readOnly) {
      return;
    }
    if (!errorMessage) {
      view.dispatch(setDiagnostics(view.state, []));
      return;
    }
    const parsed = parseLuauError(errorMessage);
    if (!parsed || parsed.line > view.state.doc.lines) {
      view.dispatch(setDiagnostics(view.state, []));
      return;
    }
    const docLine = view.state.doc.line(parsed.line);
    const leadingSpaces = docLine.text.match(/^\s*/)?.[0].length ?? 0;
    const from = Math.min(docLine.from + leadingSpaces, docLine.to);
    const to = docLine.to;
    view.dispatch(
      setDiagnostics(view.state, [
        {
          from,
          to,
          severity: 'error',
          message: parsed.message,
        },
      ]),
      { effects: EditorView.scrollIntoView(from, { y: 'nearest' }) },
    );
  }, [errorMessage, readOnly]);

  return (
    <div
      className="LuaCodeEditor"
      onDrop={onDrop}
      onMouseDown={(event) => event.stopPropagation()}
    >
      <div ref={containerRef} className="LuaCodeEditor__mount" />
    </div>
  );
};
