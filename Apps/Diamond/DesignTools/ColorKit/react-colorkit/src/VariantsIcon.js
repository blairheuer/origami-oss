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

import React from 'react';
import {css, StyleSheet} from 'aphrodite';

export default function(props) {
	return (
    <div role="presentation" {...props}>
      <div className={css(styles.rectangle)} style={{backgroundColor: '#b2b2b2'}}/>
      <div className={css(styles.rectangle)} style={{backgroundColor: '#cccccc'}}/>
      <div className={css(styles.rectangle)} style={{backgroundColor: '#e5e5e5'}}/>
    </div>
  );
}

const styles = StyleSheet.create({
  rectangle: {
    display: 'inline-block',
    height: 7,
    marginRight: '1px',
    width: 5,
  }
})
