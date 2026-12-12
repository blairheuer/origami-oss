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

#import "DEMCPSettingsSection.h"

#import <vector>

#import <AppKit/AppKit.h>
#import <DYDesktop/DYImageButton.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYSegmentedControl.h>
#import <DYDesktop/DYSwitch.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <MCPBridgeCore/DEMCPBridgePaths.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <DiamondPreferences/DEPreferences.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEMCPSettingsServerName = @"origami";

/// What connects one agent to the MCP server: what to do with `text`, and `text` itself.
struct DEMCPAgentSetup {
  NSString *name;
  NSString *instruction;
  NSString *text;
};

/// `path` quoted for a shell.
static NSString *_shellQuoted(NSString *path)
{
  NSMutableString *const quoted = [NSMutableString stringWithString:@"\""];
  for (NSUInteger index = 0; index < path.length; index++) {
    const unichar character = [path characterAtIndex:index];
    if (character == '"' || character == '\\' || character == '$' || character == '`') {
      [quoted appendString:@"\\"];
    }
    [quoted appendFormat:@"%C", character];
  }
  [quoted appendString:@"\""];
  return quoted;
}

static NSString *_claudeDesktopConfiguration(NSString *helperPath)
{
  NSData *const data =
    [NSJSONSerialization dataWithJSONObject:@{
      @"mcpServers" : @ {kDEMCPSettingsServerName : @ {@"command" : helperPath}}
    }
                                    options:NSJSONWritingSortedKeys | NSJSONWritingWithoutEscapingSlashes
                                      error:nil];
  return data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"" : @"";
}

static std::vector<DEMCPAgentSetup> _agentSetups(void)
{
  NSString *const helperPath = DEMCPBridgeStableHelperPath();
  NSString *const quotedHelperPath = _shellQuoted(helperPath);
  NSString *const runInTerminal =
    NSLocalizedString(@"Run in Terminal:", @"MCP settings instruction for an agent set up with a command");
  std::vector<DEMCPAgentSetup> setups = {
    {
      .name = @"Claude Code",
      .instruction = runInTerminal,
      .text =
        [NSString stringWithFormat:@"claude mcp add -s user %@ -- %@", kDEMCPSettingsServerName, quotedHelperPath],
    },
    {
      .name = @"Codex",
      .instruction = runInTerminal,
      .text = [NSString stringWithFormat:@"codex mcp add %@ -- %@", kDEMCPSettingsServerName, quotedHelperPath],
    },
  };
  setups.push_back({
    .name = @"Muse Code",
    .instruction = runInTerminal,
    .text = [NSString stringWithFormat:@"muse mcp add %@ -- %@", kDEMCPSettingsServerName, quotedHelperPath],
  });
  setups.push_back({
    .name = @"Claude Desktop",
    .instruction =
      NSLocalizedString(@"Add to ~/Library/Application Support/Claude/claude_desktop_config.json, then restart Claude:",
                        @"MCP settings instruction for Claude Desktop"),
    .text = _claudeDesktopConfiguration(helperPath),
  });
  return setups;
}

static NSAttributedString *_attributedString(NSString *string, NSFont *font, NSColor *color)
{
  return
    [[NSAttributedString alloc] initWithString:string
                                    attributes:@ {NSFontAttributeName : font, NSForegroundColorAttributeName : color}];
}

@implementation DEMCPSettingsSection {
  std::vector<DEMCPAgentSetup> _setups;
  DYSwitch *_serverSwitch;
  DYSegmentedControl *_agentControl;
  DYLabel *_instructionLabel;
  DYLabel *_setupLabel;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _setups = _agentSetups();
    _node = [self _newNode];
    [self reload];
  }
  return self;
}

- (void)reload
{
  _serverSwitch.state = DEPreferences.enableMCPServer ? NSControlStateValueOn : NSControlStateValueOff;
  [self _showSelectedAgent];
}

#pragma mark - Actions

- (void)_serverSwitchChanged:(DYSwitch *)sender
{
  DEPreferences.enableMCPServer = sender.state == NSControlStateValueOn;
}

- (void)_agentChanged:(DYSegmentedControl *)sender
{
  [self _showSelectedAgent];
}

- (void)_copySetup:(id)sender
{
  NSPasteboard *const pasteboard = NSPasteboard.generalPasteboard;
  [pasteboard clearContents];
  [pasteboard setString:_setupLabel.attributedString.string forType:NSPasteboardTypeString];
}

#pragma mark - Private

- (void)_showSelectedAgent
{
  const NSInteger index = _agentControl.selectedSegment;
  if (index < 0 || static_cast<size_t>(index) >= _setups.size()) {
    return;
  }
  const DEMCPAgentSetup &setup = _setups[static_cast<size_t>(index)];
  _instructionLabel.attributedString =
    _attributedString(setup.instruction, [NSFont fbeSmallSystemControlFont], [NSColor deTextSecondary]);
  _setupLabel.attributedString = _attributedString(setup.text,
                                                   [NSFont monospacedSystemFontOfSize:[NSFont smallSystemFontSize]
                                                                               weight:NSFontWeightRegular],
                                                   [NSColor labelColor]);
  [_node setNeedsLayout];
}

- (DYNode *)_newNode
{
  DYContainer *const section = [DYContainer newWithView:[DYView new]];
  section.direction = DYContainerDirectionVertical;
  section.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  section.verticalSpacing = [DYSpacing Fixed:8.];

  DYLabel *const titleLabel = [[DYLabel alloc]
    initWithAttributedString:_attributedString(
                               NSLocalizedString(@"MCP Server", @"AI settings MCP section title"),
                               [NSFont boldSystemFontOfSize:[NSFont systemFontSizeForControlSize:NSControlSizeRegular]],
                               [NSColor labelColor])];
  DYNode *const titleNode = [DYNode newWithView:titleLabel];
  titleNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [section addChild:titleNode];

  DYContainer *const serverRow = [DYContainer newWithView:[DYView new]];
  serverRow.direction = DYContainerDirectionHorizontal;
  serverRow.alignment = DYAlignmentCenter;
  serverRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  serverRow.horizontalSpacing = [DYSpacing Fixed:8.];
  DYLabel *const serverLabel = [[DYLabel alloc]
    initWithAttributedString:_attributedString(
                               NSLocalizedString(@"Allow AI agents to use Origami Studio",
                                                 @"AI settings MCP server switch"),
                               [NSFont systemFontOfSize:[NSFont systemFontSizeForControlSize:NSControlSizeRegular]],
                               [NSColor labelColor])];
  DYNode *const serverLabelNode = [DYNode newWithView:serverLabel];
  serverLabelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [serverRow addChild:serverLabelNode];
  _serverSwitch = [[DYSwitch alloc] initWithTarget:self action:@selector(_serverSwitchChanged:)];
  DYNode *const switchNode = [DYNode newWithView:_serverSwitch];
  switchNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [serverRow addChild:switchNode];
  [section addChild:serverRow];

  DYLabel *const noteLabel = [[DYLabel alloc]
    initWithAttributedString:
      _attributedString(
        NSLocalizedString(
          @"Agents read and edit your open documents through the Model Context Protocol. To connect one, set it up once:",
          @"AI settings MCP explanation"),
        [NSFont fbeSmallSystemControlFont],
        [NSColor deTextSecondary])];
  DYNode *const noteNode = [DYNode newWithView:noteLabel];
  noteNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [section addChild:noteNode];

  _agentControl = [DYSegmentedControl new];
  _agentControl.trackingMode = NSSegmentSwitchTrackingSelectOne;
  _agentControl.segmentCount = static_cast<NSInteger>(_setups.size());
  for (size_t index = 0; index < _setups.size(); index++) {
    [_agentControl setLabel:_setups[index].name forSegment:static_cast<NSInteger>(index)];
  }
  _agentControl.selectedSegment = 0;
  _agentControl.target = self;
  _agentControl.action = @selector(_agentChanged:);
  DYNode *const agentNode = [DYNode newWithView:_agentControl];
  agentNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [section addChild:agentNode];

  _instructionLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  DYNode *const instructionNode = [DYNode newWithView:_instructionLabel];
  instructionNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [section addChild:instructionNode];

  // A code block: the setup in a monospaced font on a rounded background, with its copy button inside on the right.
  DYView *const codeBlockView = [DYView new];
  codeBlockView.backgroundColor = [[NSColor labelColor] colorWithAlphaComponent:0.06];
  codeBlockView.wantsLayer = YES;
  codeBlockView.layer.cornerRadius = 6.;
  DYContainer *const setupRow = [DYContainer newWithView:codeBlockView];
  setupRow.direction = DYContainerDirectionHorizontal;
  setupRow.alignment = DYAlignmentTop;
  setupRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  setupRow.paddings = [DYEdgeInsets T:8 R:6 B:8 L:10];
  setupRow.horizontalSpacing = [DYSpacing Fixed:8.];

  _setupLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _setupLabel.enableSelection = YES;
  _setupLabel.lineBreakMode = NSLineBreakByCharWrapping;
  DYNode *const setupNode = [DYNode newWithView:_setupLabel];
  setupNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [setupRow addChild:setupNode];

  NSString *const copyTitle = NSLocalizedString(@"Copy", @"AI settings MCP copy setup button");
  DYImageButton *const copyButton = [[DYImageButton alloc]
    initWithImage:[NSImage imageWithSystemSymbolName:@"square.on.square" accessibilityDescription:copyTitle]
      ?: [NSImage new]];
  copyButton.bordered = NO;
  copyButton.toolTip = copyTitle;
  copyButton.target = self;
  copyButton.action = @selector(_copySetup:);
  DYNode *const copyNode = [DYNode newWithView:copyButton];
  copyNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [setupRow addChild:copyNode];
  [section addChild:setupRow];

  return section;
}

@end

NS_ASSUME_NONNULL_END
