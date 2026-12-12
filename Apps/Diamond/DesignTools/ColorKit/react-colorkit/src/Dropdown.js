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

import React, { Component } from 'react'
import ReactDOM from 'react-dom'
import cx from 'classnames'
import {StyleSheet, css} from 'aphrodite';

const DEFAULT_PLACEHOLDER_STRING = 'Select...'

class Dropdown extends Component {
  props: {
    style: object,
    value: Object,
    options: [Object],
  }

  constructor (props) {
    super(props)
    this.state = {
      selected: this.parseValue(props.value, props.options) || {
        label: typeof props.placeholder === 'undefined' ? DEFAULT_PLACEHOLDER_STRING : props.placeholder,
        value: {},
      },
      isOpen: false
    }
    this.mounted = true
    this.handleDocumentClick = this.handleDocumentClick.bind(this)
    this.fireChangeEvent = this.fireChangeEvent.bind(this)
  }

  componentDidMount () {
    document.addEventListener('click', this.handleDocumentClick, false)
    document.addEventListener('touchend', this.handleDocumentClick, false)
  }

  componentWillUnmount () {
    this.mounted = false
    document.removeEventListener('click', this.handleDocumentClick, false)
    document.removeEventListener('touchend', this.handleDocumentClick, false)
  }
  
  closeMenu() {
    closeMenu(null);
  }

  closeMenu (event) {
    if (event) {
      event.stopPropagation()
      event.preventDefault()
    }
    this.setState({
      isOpen: false,
    })
  }

  handleMouseDown (event) {
    if (this.props.onFocus && typeof this.props.onFocus === 'function') {
      this.props.onFocus(this.state.isOpen)
    }
    if (event.type === 'mousedown' && event.button !== 0) return
    event.stopPropagation()
    event.preventDefault()

    if (!this.props.disabled) {
      this.setState({
        isOpen: !this.state.isOpen
      })
    }
  }

  parseValue (value, options) {
    let option

    if (typeof value === 'string') {
      for (var i = 0, num = options.length; i < num; i++) {
        if (options[i].type === 'group') {
          const match = options[i].items.filter(item => item.value === value)
          if (match.length) {
            option = match[0]
          }
        } else if (typeof options[i].value !== 'undefined') {
          var optionValue = options[i].value
          if (optionValue === value || options[i].isEqualFunc && options[i].isEqualFunc(optionValue, value)) {
            option = options[i]  
          }
        }
      }
    }

    return option || value
  }

  setValue (value, label) {
    let newState = {
      selected: {
        value,
        label},
      isOpen: false
    }
    this.fireChangeEvent(newState)
    this.setState(newState)
  }

  fireChangeEvent (newState) {
    if (newState.selected !== this.state.selected && this.props.onChange) {
      this.props.onChange(newState.selected)
    }
  }

  componentDidUpdate(prevProps, prevState) {
    const props = this.props;
    if (props.value !== prevProps.value) {
      this.setState({
        selected: this.parseValue(props.value, props.options)
      });
    }
  }

  renderOption (option, backgroundStyle) {
    let value = option.value
    if (typeof value === 'undefined') {
      value = option.label || option
    }
    let label = option.label || option.value || option
    let isSelected = (option.isEqualFunc && option.isEqualFunc(value, this.state.selected.value)) 
      || value == this.state.selected.value || value === this.state.selected

  
    const classes = {
      [`${this.props.baseClassName}-option`]: true,
      'is-selected': isSelected,
    }

    const visibleOption = isSelected ? "visible" : "hidden"
    const tickStyle = {
      'visibility' : visibleOption,
    }

    return (      
      <div
        className={css(styles["option-background"], styles.hover)}
        style={backgroundStyle}
        onMouseDown={this.setValue.bind(this, value, label)}
        onClick={this.setValue.bind(this, value, label)}
        role='option'
        aria-selected={isSelected ? 'true' : 'false'}>
        <div className={css(styles.tick, styles.hover)} style={tickStyle}>✓</div>
        <div className={css(styles["option-label"], styles.hover)}>{label}</div>
      </div>
    )
  }

  buildMenu () {
    let { options, baseClassName } = this.props
    var i = 0;
    let ops = options.map((option, index, list) => {
      if (option.type === 'value') {
         var style = {
          "padding-right" : "2px",
          "padding-top" : "4px",
        };

        if ((index == list.length - 1) || (list[index + 1].type === 'divider')) {
          // if the next item has a divider, then add a divider
          style['border-bottom'] = "1px solid rgba(201, 204, 209, 1)";
          style['padding-bottom'] = "6px";
        }

        return this.renderOption(option, style);
      } else if (option.type === 'title') {
        return (      
          <div
            className={css(styles.titleRoot)} >
            <div className={css(styles.title)}>{option.label}</div>
          </div>
        )
      } 

      return;

    })

    return ops.length ? ops : <div className={`${baseClassName}-noresults`}>
                                No options found
    </div>
  }

  handleDocumentClick (event) {
    if (this.mounted) {
      if (!ReactDOM.findDOMNode(this).contains(event.target)) {
        if (this.state.isOpen) {
          this.setState({ isOpen: false })
        }
      }
    }
  }

  isValueSelected () {
    return typeof this.state.selected === 'string' || this.state.selected.value !== {}
  }

  render () {
    const {
      style,
      className
    } = this.props;

    const disabledClass = this.props.disabled ? 'Dropdown-disabled' : ''
    const placeHolderValue = typeof this.state.selected === 'string' ? this.state.selected : this.state.selected.label

    const value = (<div className={css(styles.placeholderContainer)}><div className={css(styles.placeholder)}>
      {placeHolderValue}
    </div><div className={css(styles.icon)}/></div>)
    const menu = this.state.isOpen ?<div className={css(styles["menu-container"])}><div className={css(styles.menu)} aria-expanded='true'>
      {this.buildMenu()}
    </div></div> : null

    return (
      <div className={cx('Dropdown-root',css(styles.root), className)} style={style}>
        <div className={css(styles.control)} onMouseDown={this.handleMouseDown.bind(this)} onTouchEnd={this.handleMouseDown.bind(this)} aria-haspopup='listbox'>
          {value}
        </div>
        {menu}
      </div>
    )
  }
}

const styles = StyleSheet.create({
  root: {
  },
  "menu-container" : {
    position: "absolute",
    top: "32px",
    "z-index": "2",
    "background-color" : "clear",
    width : "100%",
    height : "100%",
  },
  menu: {
    "border-color": "rgba(201, 204, 209, 1)",
    "border-width" : "1px",
    "border-style" : "solid",
    "border-radius": "4px",
    "background-color" : "rgba(237, 238, 237 ,0.96)",
    margin : "8px",
    "box-shadow" : "0px 4px 4px 0 rgba(0, 0, 0, 0.25)",
    width: "85%",
    "max-height": "90%",
    "overflow-y" : "auto",
  },
  control: {
    "background" : "#fff",
    "border-style": "solid",
    "border-color": "rgba(0,0,0,0.15)",
    "border-radius": "4px",
    margin : "8px",
    "box-shadow" : "0px 1px 1px -1px rgba(0, 0, 0, 0.15)",
    "height" : "24px",
    "border-width" : "1px", 
    overflow : "hidden",
    "text-overflow" : "ellipsis",
  },
  placeholderContainer: {
    "margin-top" : "1px",
    "display" : "flex",
    "align-items" : "center",
  },
  placeholder: {
    display: "inline-block",
    "vertical-align": "middle",
    "font-size": "13px",
    "white-space" : "nowrap",
    overflow : "hidden",
    "text-overflow" : "ellipsis",
    margin : "2px 0px 0px 8px",
    "flex-grow" : "1",
    "max-width" : "calc(100% - 32px)",
  },
  icon: {
    display: "inline-block",
    "vertical-align": "middle",
    background: "black",
    width:"8px",
    height:"8px",
    "-webkit-mask-image":"url(data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAAXNSR0IArs4c6QAAAHVJREFUOBHVktENgCAMRHE83dE5HE/7TCHYcFX/tEkDoXcPLqGU39dkCejZk2y27r5XS9SXxU0YV2sEqpihQUvjvQAySDQ3wGgQX3KryQTZjAStlLDPnEU8QSMIptoxWru93yjII3MFRYg0I1TF7M0HU5yvnx86kDuWwP2bzQAAAABJRU5ErkJggg==)",
    "-webkit-mask-size" : "cover",
    margin : "1px 8px 0px 8px",
  },
  divider: {
    height:"1px",
    width: "100%",
    "background-color": "rgba(201, 204, 209, 1)",
    clear : "both",
    display : "block",
  },
  hover: {
    ":hover" : {
      "background-color" : "rgba(24, 119, 242, 1)",
      "font-color" : "white",
      "color" : "white",
    }
  },
  "option-background": {
    width: "100%",
    clear : "both",
    display: "flex",
  },
  "option-label": {
    "font-size": "14px",
    clear : "right",
    display: "inline-block", 
    overflow : "hidden",
  },
  "tick" : {
    display: "inline-block",
    float: "left",
    "font-size": "14px",
    padding: "0px 8px"
  },
  "titleRoot": {
    'padding-top' : "6px",
    'padding-left': "25px",
  },
  "title" : {
    "color" : "rgba(138, 141, 145, 1)",
    "font-size" : "14px",
    "font-weight" : "bold",
     "white-space" : "nowrap",
    overflow : "hidden",
    "text-overflow" : "ellipsis",
  }
});

Dropdown.defaultProps = { baseClassName: 'Dropdown' }
export default Dropdown
