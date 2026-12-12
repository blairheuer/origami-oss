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

import ColorLib from 'color';
import React from 'react';
import {css, StyleSheet} from 'aphrodite';
import cx from 'classnames';
import injectCSS from './util/injectCSS';

import defaultTheme from './themes/default';

export default class ColorKitRoot extends React.Component {
  static defaultProps = {
    theme: defaultTheme,
  };

  static childContextTypes = {
    themeStyles: React.PropTypes.object
  };

  getChildContext() {
    return {
      themeStyles: StyleSheet.create(this.props.theme),
    };
  }

  componentDidMount() {
    injectCSS('color-kit-root-styles', cssContents);
  }

  render() {
    const {
      className,
      theme,
      ...props
    } = this.props;

    const themeStyles = StyleSheet.create(theme);
    return (
      <div
        className={cx(
          'ColorKit-root',
          css(styles.root),
          css(themeStyles.root),
          className
        )}
        {...props}
      />
    );
  }
}

const styles = StyleSheet.create({
  root: {
    fontFamily: `-apple-system, BlinkMacSystemFont, "San Francisco",
                 ".SFNSText-Regular", "Segoe UI", "Roboto", "Oxygen", "Ubuntu",
                 "Cantarell", "Fira Sans", "Droid Sans", "Helvetica Neue",
                 sans-serif`,
    fontSize: 11,
    letterSpacing: '.05px',
    lineHeight: 1.30,
  }
});

const cssContents = `
  .ColorKit-root, .ColorKit-root * {
    /* reset */
    box-sizing: border-box;
    margin: 0;
    padding: 0;

    /* nativeify */
    cursor: default;
    user-select: none;
    -webkit-user-select: none;
  }

  .ColorKit-root ul {
    /* reset */
    list-style: none;
    padding: 0;
    margin: 0;
  }
`
