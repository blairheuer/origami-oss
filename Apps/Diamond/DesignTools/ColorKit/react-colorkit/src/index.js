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

/**
 *
 * @flow
 */

import ColorLib from 'color';
import React from 'react';
import ReactDOM from 'react-dom';
import ColorKitRoot from './ColorKitRoot';
import ColorPicker from './ColorPicker';
import ColorSystemPicker from './ColorSystemPicker';
import InfoPane from './InfoPane';
import {StyleSheet, css} from 'aphrodite';
import cx from 'classnames';

import type {Color, Palette} from './types';

import variantsAndSelfByLum from './variantsAndSelfByLum';

export default class ColorKit extends React.Component {
	props: {
		className: string,
		availableColorSystems: [Object],
		selectedSystemId: string,
		onColorChange: (value: string) => void,
		onColorSystemChange: (selectedSystem : Object) => void,
		onColorModeChange: (mode : string) => void,
		onSketchButtonClick: () => void,
		selectedColorGroupOrThemeId:string,
		selectedColorMode:string,
		other: React.Component<*, *, *>,
		palette: Palette,
		theme: Object,
		value: Object,
		isSketch: bool,
		documentColorsView: ?React.Node,
	}

	componentDidMount() {
		ReactDOM.findDOMNode(this).addEventListener('keydown', this.handleKeyDown);
	}

	componentWillUnmount() {
		ReactDOM.findDOMNode(this).removeEventListener('keydown', this.handleKeyDown);
	}

	handleKeyDown = event => {
		if ([37, 38, 39, 40].indexOf(event.keyCode) === -1) { // only for direction keycodes
			return;
		}
		event.preventDefault();
		const {groups} = this.props.palette;
		(groups || []).find((group, groupIndex, groupArray) => {
			const {colors} = group;
			return (colors || []).find((color, colorIndex, colorArray) => {
				const {variants, identifier} = color;
				const allVariants = variants ? variantsAndSelfByLum(color) : [color];
				return (allVariants || []).find((variant, variantIndex, variantArray) => {
					if (this.props.value === variant.identifier) {
						switch(event.keyCode) {
							case 37: { // left
								if (variantIndex > 0) {
									this.props.onColorChange(variantArray[variantIndex - 1].identifier);
								}
								break;
							};
							case 38: { // up
								if (colorIndex > 0) {
									this.props.onColorChange(colorArray[colorIndex - 1].identifier);
								} else if (groupIndex > 0) {
									const prevGroup = groupArray[groupIndex - 1];
									this.props.onColorChange(prevGroup.colors[prevGroup.colors.length - 1].identifier);
								}
								break;
							};
							case 39: { // right
								if (variantIndex < variantArray.length - 1) {
									this.props.onColorChange(variantArray[variantIndex + 1].identifier);
								}
								break;
							};
							case 40: { // down
								if (colorIndex < colorArray.length - 1) {
									this.props.onColorChange(colorArray[colorIndex + 1].identifier);
								} else if (groupIndex < groupArray.length - 1) {
									const nextGroup = groupArray[groupIndex + 1];
									this.props.onColorChange(nextGroup.colors[0].identifier);
								}
								break;
							};
						}
						return true;
					}
				});
			});
		});
	}

	render() {
		const {
			className,
			other,
			onColorChange,
			theme,
			value,
			availableColorSystems,
			selectedSystemId,
			selectedColorGroupOrThemeId,
			selectedColorMode,
			onColorSystemChange,
			onColorModeChange,
			onSketchButtonClick,
			palette,
			isSketch,
			documentColorsView,
			...props
		} = this.props;

		var colorMode = palette && palette.colorMode;
		return (
			<ColorKitRoot
				className={css(styles.root)}
				theme={theme}
				{...props}>
				<ColorSystemPicker
					availableColorSystems={availableColorSystems}
					onColorSystemChange={onColorSystemChange}
					onColorModeChange={onColorModeChange}
					selectedSystemId={selectedSystemId}
					selectedColorGroupOrThemeId={selectedColorGroupOrThemeId}
					selectedColorMode={selectedColorMode}
					onSketchButtonClick={onSketchButtonClick}
					isSketch={isSketch}
					style={{flexShrink:0}}/>
				{documentColorsView ? (
					<div className={css(styles.documentColorsContainer)}>
						{documentColorsView}
					</div>
				) : (
					<ColorPicker
						onColorChange={onColorChange}
						palette={palette}
						style={{flexGrow:1, overflow:"auto"}}
						value={value}
					/>
				)}
				{
					(!documentColorsView && palette && value && colorMode === value.colorMode) ?
					(<div className={cx(css(styles.info), css(styles[`${colorMode}Info`]))}>
					{other}
					<InfoPane
						onColorChange={onColorChange}
						colorMode={colorMode}
						palette={palette}
						value={value}
					/>
					</div>) : null
				}
			</ColorKitRoot>
		)
	}
}

const styles = StyleSheet.create({
  root: {
    display: 'flex',
    flexDirection: 'column',
    height: 'inherit',
    maxHeight: 'inherit',
    maxWidth: 'inherit',
    width: 'inherit',
  },
  info: {
    display: 'flex',
    borderTop: '1px solid #CCD0D5', // fds-gray-25
    flexShrink: 0,
  },
	darkInfo: {
		'background-color': "rgba(36,37,38,1)",
	},
  documentColorsContainer: {
    flex: 1,
    overflow: 'auto',
  },
});
