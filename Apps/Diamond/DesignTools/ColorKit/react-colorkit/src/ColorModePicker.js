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

import React, { Component } from 'react';
import PropTypes from 'prop-types';
import {StyleSheet, css} from 'aphrodite';
import defaultIcon from './color-mode-default-icon.png';
import darkIcon from './color-mode-dark-icon.png';

function getIconForSegment(segment, segments) {
    if (segment === 'dark') return darkIcon;
    if (segment === 'light') return defaultIcon;
    // "default" depends on context: if the other mode is "light", then default is dark
    if (segments.includes('light')) return darkIcon;
    return defaultIcon;
}

export default class ColorModePicker extends Component {
    constructor(props) {
        super(props);
        this.renderSegments = this.renderSegments.bind(this);
    }

    _getSelectedSegment() : Number {
        return Math.max(this.state.segments.indexOf(this.props.selectedValue), 0);
    }

    onChange = selectedSegment => {
        this.props.onColorModeChange(this.props.segments[selectedSegment]);
    };

    renderSegments = () => {
        return (
            this.props.segments.map((segment, i) => {
                var icon = `url(${getIconForSegment(segment, this.props.segments)})`;
                const iconStyle = {
                    "-webkit-mask-image" : icon,
                    "-webkit-mask-box-image" : icon,
                }

                if (segment === this.props.selectedValue) {
                    return (
                        <div className={css(styles.option, styles.selected)}>
                            <div className={css(styles.icon, styles["icon-selected"])}
                            style={iconStyle}
                            />
                        </div>
                    );
                } else {
                    return(
                            <div className={css(styles.option)}
                                onClick={() => this.onChange(i)}>
                                <div className={css(styles.icon)}
                                style={iconStyle}
                                />
                            </div>
                        );
                }
            })
        )
    }

    render() {
        const {style, segments} = this.props;
        if (segments.length <= 1) {
            return null;
        }

        return (
            <div className={css(styles.root)} style={style}>
                {
                    this.renderSegments()
                }
            </div>
        );
    }
}

ColorModePicker.propTypes = {
    segments: PropTypes.arrayOf(PropTypes.string).isRequired,
    selectedValue: PropTypes.string,
};

const styles = StyleSheet.create({
    root : {
        "border-color" : "#000",
        "box-sizing": "border-box",
        direction: "ltr",
        display: "table",
        "border-style": "solid",
        "border-color": "rgba(0,0,0,0.15)",
        "border-radius": "4px",
        margin : "8px 8px 8px 0px",
        "box-shadow" : "0px 1px 1px -1px rgba(0, 0, 0, 0.15)",
        "min-height" : "22px",
        "border-width" : "1px",
        "overflow" : "hidden",
    },
    option : {
        background : '#fff',
        padding: "4px 10px 5px 10px",
        display: "inline-block",
    },
    selected : {
        background : "rgba(24, 119, 242, 1)"
    },
    icon : {
        display: "inline-block",
        "vertical-align": "middle",
        background: "black",
        width:"12px",
        height:"12px",
        "-webkit-mask-size" : "cover",
    },
    "icon-selected" : {
        background: "white",
    }
});
