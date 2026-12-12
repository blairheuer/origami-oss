/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

const path = require('path');
const webpack = require('webpack');
const CopyWebpackPlugin = require('copy-webpack-plugin');
const HtmlWebpackPlugin = require('html-webpack-plugin');

const COLORKIT_ROOT = path.join(__dirname, 'designpack-colorkit');
const packagejson = require(path.join(COLORKIT_ROOT, 'package.json'));

module.exports = {
  devtool: 'source-map',
  context: COLORKIT_ROOT,
  entry: ['./src/index.js'],
  output: {
    path: process.env.OUT || `${COLORKIT_ROOT}/dist`,
    filename: '[name].bundle.js',
    chunkFilename: '[id].bundle.js',
  },
  module: {
    loaders: [
      {
        test: /\.js$/,
        exclude: /node_modules/,
        loader: 'babel-loader'
      },
      {
        test: /\.json$/,
        loader: 'json-loader'
      },
      {
        test: /\.(png|svg|jpg|gif)$/,
        use: [
          'file-loader',
          ],
      },
    ],
  },
  plugins: [
    new webpack.DefinePlugin({
      'process.env': {
        NODE_ENV: JSON.stringify('production')
      },
      __DEV__: JSON.stringify(process.env.NODE_ENV !== 'production'),
      __PACKAGE_VERSION__: JSON.stringify(packagejson.version),
    }),
    new HtmlWebpackPlugin({
      template: 'src/index.ejs',
      title: 'ColorKit',
    })
  ],
  resolve: {
    alias: {
      'react-colorkit': path.join(__dirname, 'react-colorkit'),
    },
  },
};
