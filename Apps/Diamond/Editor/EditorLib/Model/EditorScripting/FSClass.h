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
/// Class that interfaces with macOS File system to be able to read and write files from JS Scripting.
///
/// The methods available on the JS side are:
// clang-format off
  ///
  /// @function readFile(path, callback)
  /// Reads a text file (txt, json, csv, etc). This method is not suitable for reading images or any other file type.
  /// @arg {string} path the full path to the file.
  /// @arg callback This method would be called once the file is fully loaded in memory. The argument on the callback would be the content as a string or resource object
  /// and error which can be null if everything went fine.
  /// @example
  /// FS.readFile("/Users/user/file.txt", (content, err) => {
  ///   if (err) {
  ///     console.log('Error loading file:' + err);
  ///     return;
  ///   }
  ///   console.log('response: ' + retValue);
  /// });
  ///
  /// @function writeFile(path, content, callback)
  /// Writes a text file. This method is not suitable for writing images or any other file type.
  /// @arg {string} path the full path to the file.
  /// @arg {string|Resource} content to write to the file.
  /// @arg callback This method would be called once the file has finished writting to disk. The argument on the callback would be
  /// and error which can be null if everything went fine.
  /// @example
  /// FS.writeFile("/Users/user/file.txt", "Hello World", (err) => {
  ///   if (err) {
  ///     console.log('Error writting file:' + err);
  ///   }
  /// });
  ///
  /// @function contentsOfDirectory(path)
  /// Returns a list of all files containing inside a directory (non-recursively).
  /// @arg {string} path the full path to the directory.
  /// @returns {array} of paths of all the files inside the directory.
  /// @example
  /// FS.contentsOfDirectory( '/Users/user/Documents').forEach(file => console.log(element));
  ///
  /// @function isDirectory(path)
  /// Returns whether the path is a directory or not.
  /// @arg {string} path the full path to the directory.
  /// @returns {boolean} if the path is a directory or not.
  /// @example
  /// if (FS.isDirectory( '/Users/user/Documents')) {
  ///   console.log('valid directory');
  /// }
  ///
// clang-format on
class FSClass {
public:
  /// Needs to call this method before starting to execute scripts to hook UI methods to this object.
  void installOnRuntime(facebook::jsi::Runtime &rt);

private:
  facebook::jsi::Function readFn(facebook::jsi::Runtime &);
  facebook::jsi::Function writeFn(facebook::jsi::Runtime &);
  facebook::jsi::Function dirContentFn(facebook::jsi::Runtime &);
  facebook::jsi::Function isDirectoryFn(facebook::jsi::Runtime &);
};
} // namespace diamond::editor::scripting
