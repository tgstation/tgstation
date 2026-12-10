import path from 'node:path';

import { defineConfig } from '@rspack/cli';
import rspack, { type StatsOptions } from '@rspack/core';

export function createStats(verbose: boolean): StatsOptions {
  return {
    assets: verbose,
    builtAt: false,
    cached: false,
    children: false,
    chunks: false,
    colors: true,
    entrypoints: true,
    hash: false,
    modules: false,
    performance: false,
    timings: verbose,
    version: verbose,
  };
}

const dirname = path.resolve();

// rsdoctor drags in a pile of deps, so only load it when someone asked for it
const analyzePlugins = process.env.RSDOCTOR
  ? [new (await import('@rsdoctor/rspack-plugin')).RsdoctorRspackPlugin()]
  : [];

export default defineConfig({
  context: dirname,
  cache: {
    type: 'persistent',
    buildDependencies: [import.meta.filename],
  },
  devtool: false,
  entry: {
    tgui: './packages/tgui',
    'tgui-panel': './packages/tgui-panel',
    'tgui-say': './packages/tgui-say',
    'tgui-chat-dark': './packages/tgui-chat-dark',
    'tgui-escape-menu': './packages/tgui-escape-menu',
    'tgui-lobby': './packages/tgui-lobby',
  },
  mode: 'production',
  module: {
    rules: [
      {
        test: /\.([tj]s(x)?|cjs)$/,
        type: 'javascript/auto',
        use: [
          {
            loader: 'builtin:swc-loader',
            options: {
              jsc: {
                parser: {
                  syntax: 'typescript',
                  tsx: true,
                },
                transform: {
                  react: {
                    runtime: 'automatic',
                  },
                },
              },
            },
          },
        ],
      },
      {
        test: /\.(s)?css$/,
        type: 'javascript/auto',
        use: [
          rspack.CssExtractRspackPlugin.loader,
          'css-loader',
          {
            loader: 'sass-loader',
            options: {
              api: 'modern-compiler',
              implementation: 'sass-embedded',
            },
          },
        ],
      },
      {
        test: /\.(png|jpg)$/,
        type: 'asset/resource',
        generator: {
          filename: '[name][ext]',
        },
      },

      {
        test: /\.svg$/,
        oneOf: [
          {
            issuer: /\.(s)?css$/,
            type: 'asset/inline',
          },
          {
            type: 'asset/resource',
          },
        ],
        generator: {
          filename: '[name][ext]',
        },
      },
    ],
  },
  optimization: {
    emitOnErrors: false,
    // the minifier does one file per thread, so one giant tgui.bundle.js minifies on a single core.
    // split it so the pieces minify in parallel, and an interface edit doesn't re-minify react
    splitChunks: {
      cacheGroups: {
        vendor: {
          test: /[\\/]node_modules[\\/]/,
          chunks: (chunk) => chunk.name === 'tgui',
          name: 'tgui-vendor',
          enforce: true,
        },
        interfaces: {
          test: /[\\/]packages[\\/]tgui[\\/]interfaces[\\/]/,
          chunks: (chunk) => chunk.name === 'tgui',
          name: 'tgui-interfaces',
          enforce: true,
        },
      },
    },
  },
  output: {
    path: path.resolve(dirname, 'public'),
    filename: '[name].bundle.js',
    chunkFilename: '[name].bundle.js',
    chunkLoadTimeout: 15000,
    publicPath: '/',
    assetModuleFilename: '[name][ext]',
  },
  performance: {
    hints: false,
  },
  plugins: [
    new rspack.CssExtractRspackPlugin({
      chunkFilename: '[name].bundle.css',
      filename: '[name].bundle.css',
    }),
    new rspack.EnvironmentPlugin({
      NODE_ENV: 'production',
    }),
    new rspack.CircularDependencyRspackPlugin({
      failOnError: true,
      exclude: /node_modules/,
    }),
    new rspack.IgnorePlugin({
      resourceRegExp: /\.test\.tsx?$/,
      contextRegExp: /__mocks__/,
    }),
    // no sourceMappingURL comment: the game hands out map urls itself, and only on CDN servers
    new rspack.SourceMapDevToolPlugin({
      test: /^tgui(-panel|-vendor|-interfaces)?\.bundle\.js$/,
      filename: '[file].map',
      append: false,
      noSources: true,
    }),
    ...analyzePlugins,
  ],
  resolve: {
    extensions: ['.tsx', '.ts', '.js', '.jsx'],
    alias: {
      tgui: path.resolve(dirname, './packages/tgui'),
      'tgui-panel': path.resolve(dirname, './packages/tgui-panel'),
      'tgui-say': path.resolve(dirname, './packages/tgui-say'),
      'tgui-escape-menu': path.resolve(dirname, './packages/tgui-escape-menu'),
      'tgui-lobby': path.resolve(dirname, './packages/tgui-lobby'),
      'tgui-dev-server': path.resolve(dirname, './packages/tgui-dev-server'),
    },
  },
  stats: createStats(true),
  target: ['web', 'browserslist:edge >= 123'],
});
