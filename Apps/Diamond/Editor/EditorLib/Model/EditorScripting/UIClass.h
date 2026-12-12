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

namespace facebook::jsi {
class Runtime;
class Function;
}

namespace diamond::editor::scripting {
/// Class that interfaces with AppKit to provide certain UI facilities for JS Scripting.
///
/// The methods available on the JS side are:
// clang-format off
  ///
  /// @function alert(message, buttons, callback)
  /// Presents a model alert message with a set of buttons, once the user dismisses the alert
  /// the callback is called
  /// @arg {string} message to be displayed  on the alert.
  /// @arg {array} buttons. Array of strings with their label names. The first one would be highlighted in the UI.
  /// @arg callback This method would be called when the user dismisses the alert, the argument on the callback would be a number
  /// which is the index of the button clicked by the user.
  /// @example
  /// UI.alert("Do you want to continue?", ['OK', 'Cancel'], (retValue) => {
  ///   console.log('response: ' + retValue);
  /// });
  ///
  /// @function prompt(message, callback)
  /// Presents a modal with an input text field, once the user dismisses the dialog the callback is called.
  /// @arg {string} message to be displayed on the dialog.
  /// @arg callback. This method would be called when the user dismisses the dialog, the argument on the callback is a string
  /// that contains the user input or empty if the user clicks on cancel button.
  /// @example
  /// UI.prompt("What do you want to say?", (retValue) => {
  ///   console.log(retValue);
  /// });
  ///
  /// @function fileDialog(options, callback)
  /// Presents the macOS File Picker dialog so the user can choose either a file or a directory based on the options parameter.
  /// @arg {json} options. Optional parameters that change the behavior of the file dialog the available properties are:
  /// multiple: boolean value, default is false. When true allows the user to select more than one file.
  /// directories: boolean value, default is false. When true the dialog only allows to select directories instead of files.
  /// accepts: an array with the file extensions the dialog allows to select, by default is empty and empty means accepts all file types.
  /// @arg callback. This method would be called when the user dismisses the file dialog. the argument on the callback would be an array with the URLs of all selected files or directories
  /// @example
  /// UI.fileDialog( {multiple:false, accepts:["js","txt"]}, (retValue) => {
  ///   console.log('first file selected is:' + retValue[0]);
  /// });
  ///
// clang-format on
class UIClass {
public:
  /// Needs to call this method before starting to execute scripts to hook UI methods to this object.
  void installOnRuntime(facebook::jsi::Runtime &rt);

private:
  facebook::jsi::Function alertFn(facebook::jsi::Runtime &);
  facebook::jsi::Function promptFn(facebook::jsi::Runtime &);
  facebook::jsi::Function fileDialogFn(facebook::jsi::Runtime &);
};
} // namespace diamond::editor::scripting
