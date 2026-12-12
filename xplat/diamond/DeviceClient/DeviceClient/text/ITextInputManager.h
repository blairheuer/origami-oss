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

#pragma once
#include <diamond/foundation/render_text_input_generated.h>

namespace diamond::client::text {

// Device Interface for handling text input for text fields, usually to connect
// to keyboard inputs
class ITextInputManager {
 public:
  virtual ~ITextInputManager() = default;

  // This will be called when the text input is updated
  virtual void textInputDidUpdate(const std::string& text);

  // This will take in the text input status and handle the keyboard, and it
  // will return how the status is handled, so the caller can react according
  void handleTextInputStatus(
      const diamond::engine::RendererTextInputStatus& textInputStatus,
      std::function<bool(void)> hasTextInputRendered);
  std::optional<engine::RendererTextInput> textInput();

  // This is when the return/done/next/etc are pressed on the keyboard
  virtual void onPressActionKey();
  void textInputWasSent();
  void setKeyboardHeight(
      diamond::engine::Float height,
      diamond::engine::Float progress,
      bool fakeKeyboardTapped);

  diamond::engine::FrameNumber textFieldLastChangedFrame();
  void rendererDidUpdateFrameNumber(diamond::engine::FrameNumber frameNumber);

 private:
  void setInitialText_(
      const diamond::engine::PatchIndexPath& editingTextLayerPath,
      const std::string& text);
  void onTextInputDidChange_();

 protected:
  bool textInputNeedToBeSent_ = false;
  diamond::engine::FrameNumber currentRendererFrame_ = 1;
  diamond::engine::FrameNumber textFieldLastChangedFrame_ = 0;
  engine::RendererTextInput textInput_ = {};
  diamond::engine::PatchIndexPath editingTextLayerPath_;
  virtual void beganTextEditing(
      const diamond::engine::PatchIndexPath& layerPathIndex,
      const std::string& startingText,
      bool multiline,
      diamond::engine::KeyboardType keyboard,
      diamond::engine::KeyboardTheme theme,
      bool spellCheckEnabled) = 0;

  virtual void updateEditingText(
      const diamond::engine::PatchIndexPath& layerPathIndex,
      const std::string& text,
      std::function<bool(void)> hasTextInputRendered) = 0;

  virtual void endedTextEditing(
      const diamond::engine::PatchIndexPath& layerPathIndex) = 0;
  virtual void switchTextEditingInput(
      const diamond::engine::PatchIndexPath& fromLayer,
      const diamond::engine::PatchIndexPath& toLayer,
      const std::string& startingText,
      bool multiLine,
      diamond::engine::KeyboardType keyboard,
      diamond::engine::KeyboardTheme theme,
      bool spellCheckEnabled) = 0;
};
} // namespace diamond::client::text
