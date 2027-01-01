import type { ErrorInfo } from 'react';
import { configAtom, store } from './events/store';
import { logger } from './logging';
import { retraceStack } from './retrace';

async function showRetracedStack(stack: string): Promise<void> {
  const retraced = await retraceStack(stack);
  if (retraced === stack) {
    return;
  }
  // helpers.js keeps every fatal stack it showed in onerror.__stack__
  const onerror = window.onerror as OnErrorEventHandler & {
    __stack__?: string;
    errorCount?: number;
  };
  if (onerror?.__stack__) {
    onerror.__stack__ = onerror.__stack__.replace(stack, () => retraced);
    const errorStack = document.getElementById('FatalError__stack');
    if (errorStack) {
      errorStack.textContent = onerror.__stack__;
    }
  }
  if (Byond.strictMode || (onerror?.errorCount ?? 0) <= 1) {
    Byond.sendMessage({
      type: 'log',
      message: `Retraced: ${retraced}`,
    });
  }
}

/**
 * Creates a function, which can be assigned to window.__augmentStack__
 * to augment reported stack traces with useful data for debugging.
 */
export const createStackAugmentor =
  () =>
  (stack: string, error?: Error): string => {
    error = error || new Error(stack.split('\n')[0]);
    error.stack = error.stack || stack;

    logger.log('FatalError:', error);
    const config = store.get(configAtom);

    const augmented =
      stack +
      '\nUser Agent: ' +
      navigator.userAgent +
      '\nState: ' +
      JSON.stringify({
        ckey: config?.client?.ckey,
        interface: config?.interface,
        window: config?.window,
      });
    showRetracedStack(augmented);
    return augmented;
  };

// same as react's default (hand the error to window.onerror), plus the component stack
export function reportUncaughtError(error: unknown, errorInfo: ErrorInfo) {
  if (error instanceof Error && errorInfo.componentStack) {
    error.stack = `${error.stack}\n\nComponent stack:${errorInfo.componentStack}`;
  }
  reportError(error);
}
