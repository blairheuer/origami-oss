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

#include <boost/bimap.hpp>
#include <diamond/foundation/type_info.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
namespace LayerPorts {
// These values must be kept in sync with Editor/PatchLibrary/DECommonPorts.h
// Some ports are deprecated. Those are referenced in DEDeprecatedPorts.h as
// they can be used during upgrade

enum LayerPortTag : PortTag {
  // General
  Enable = 1,
  Position = 2,
  Size = 3,
  Rotation = 4,
  Pivot = 5,
  BackgroundColor = 6,
  Opacity = 7,
  // Transform      = 8, // Deprecated, bring back if needed.
  Image = 9,
  Shape = 10,
  ForegroundColor = 11,
  Text = 12,
  Scale = 13,
  Anchor = 14,
  // Model          = 15, // Deprecated and shouldn't be used
  FontName = 16,
  FontSize = 17,
  StrokeColor = 18,
  // NOTE: Nothing for 19!
  StrokeWidth = 20,
  StrokeStart = 21,
  StrokeEnd = 22,
  Video = 23,
  Radius = 24,
  // NOTE: Nothing for 25!
  ContentMode = 26,
  LineCap = 27,
  MasksToBounds = 28,
  BorderPosition = 29,
  PositionType = 30,
  DesignSystem = 31,
  ColorStyle = 32,
  DesignSystemPlatform = 33,
  LineJoin = 34,
  ImageReload = 35,
  ImageURL = 36,
  NetworkImage = 37,
  BlendMode = 38,
  ContentLayerEffects = 39,
  SmoothCorners = 40,
  SublayerStacking = 41,
  ZIndex = 42,

  LayerID = 100,

  // Particle System
  Lifetime = 101,
  BirthRate = 102,
  Velocity = 103,
  VelocityVariance = 104,
  Angle = 105,
  AngleVariance = 106,
  Acceleration = 107,
  SizeVariance = 108,
  SizeDelta = 109,
  ColorChange = 110,
  RandomSeed = 111,

  // Gradient
  Color1 = 121,
  Color2 = 122,
  StartPosition = 123,
  EndPosition = 124,
  GradientType = 125,

  // Video
  Play = 141,
  Scrub = 142,
  ScrubTime = 143,
  Rate = 144,
  Loop = 145,
  Volume = 146,
  PlaybackType = 147,
  URL = 148,

  // Shadow
  ShadowColor = 160,
  ShadowOpacity = 161,
  ShadowOffset = 162,
  ShadowRadius = 163,

  // Blur
  BlurRadius = 171,
  BlurSaturation = 172,
  BlurScale = 173,

  // Liquid Glass
  ReflectiveProps = 174,
  CloneSourceLayer = 175,
  ReflectiveContainerSmoothness = 176,
  ReflectiveContainerProps = 177,
  ReflectiveContainerGaussianRadius = 178,
  ReflectiveElementOperation = 179,

  // Text
  CharacterSpacing = 180,
  LineHeight = 181,
  ParagraphSpacing = 182,
  TextAlignment = 183,
  VerticalAlignment = 184,
  TextDecorator = 185,
  TextTransform = 186,
  // Nothing for 187 - Deprecated
  TextAttributes = 188,
  AttributesOverride = 189,
  DesignSystemTextStyle = 190,
  TextTruncation = 191,

  // Text Input
  BeginEditing = 301,
  EndEditing = 302,
  SetText = 303,
  KeyboardType = 304,
  MultiLine = 305,
  KeyboardTheme = 306,
  KeyboardSpellCheck = 307,

  // Flexbox
  FlexDirection = 401,
  // Nothing for 402 - Deprecated
  FlexAlignItems = 403,
  // Nothing for 404 - Deprecated
  FlexMargin = 405,
  FlexPadding = 406,
  FlexSpacing = 407,
  FlexLayoutEnabled = 408,
  FlexAlignSelf = 409,
  // Nothing for 410 -> 416 - Deprecated
  LayoutWithCapHeightBaseline = 417,

  // Keyframes
  VectorData = 501,
  KeyframesFile = 502,
  // deprecated: IllustrationFile = 503,
  // deprecated: IllustrationConfiguration = 504,
  LottieAnimation = 505,

  // JavaScript Layer
  RenderLayerType = 510,
  StandardShape = 511,

  // Illustration
  // deprecated: IllustrationSectionDynamicPortMin = 10000,
  // deprecated: IllustrationSectionDynamicPortMax = 11000,
  // deprecated: IllustrationColor = 11001,

  // Map
  MapCenter = 12000,
  MapSpan = 12001,
  MapPOI = 12002,
  MapAppearance = 12003,
  MapAnnotations = 12004,
  MapConfiguration = 12005,
  MapShowScale = 12006,
  MapShowCompass = 12007,
  MapUserLocationMode = 12008,

  // Perspective Group
  Perspective = 12100, // Depth strength via m34 = -1/perspective
  PerspectiveOrigin = 12101, // Vanishing point position
  PerspectiveRotation = 12102, // Group tilt

  // Shader Layer
  SHADER_SKSL_SOURCE = 14001,
  SHADER_METAL_SOURCE = 14002,
  SHADER_UNIFORMS = 14003,

  // Shader Layer Dynamic Uniform Ports (14100-14199)
  // These tags are assigned to dynamic uniform ports created from SKSL shader
  // uniforms. The tag index maps to uniform names via the SHADER_UNIFORMS JSON.
  SHADER_UNIFORM_BASE = 14100,
  SHADER_UNIFORM_MAX = 14199,

  // 3D Scene Layer
  View3DImageBasedLightingEnabled = 14201,
  View3DImageBasedLightingImage = 14202,
  View3DImageBasedLightingIntensity = 14203,
  View3DImageBasedLightingShowBackground = 14204,
  View3DFieldOfView = 14209,
  View3DCameraNear = 14210,
  View3DCameraFar = 14211,
  View3DCameraProjectionType = 14212,
  View3DCameraPosition = 14213,
  View3DCameraRotation = 14214,
  Model3DOrigin = 14254,
  Model3DOriginRotation = 14255,
  Model3DOriginScale = 14256,
  Model3DOriginOrientation = 14257,
  Setup3D = 14258,
  Model3DAnimation = 14259,

  // Other typed tags
  AlternateAudio = 15000,
  AlternateColor = 15001,
  AlternateEffect = 15002,
  AlternateImage = 15003,
  AlternateModel3D = 15085,
  AlternateLabel = 15004,
  AlternateSound = 15005,
  AlternateText = 15006,
  AlternateURL = 15007,
  AlternateVideo = 15008,
  Audio = 15009,
  Avatar = 15010,
  Background = 15011,
  BottomColor = 15012,
  BottomImage = 15013,
  BottomText = 15014,
  Color = 15015,
  Description = 15016,
  Effect = 15017,
  Email = 15018,
  Model3D = 15086,
  EndImage = 15019,
  EndText = 15020,
  Icon = 15021,
  JSON = 15022,
  Label = 15023,
  LargeImage = 15024,
  LargeLabel = 15025,
  LargeText = 15026,
  Lastname = 15027,
  MediumImage = 15028,
  MediumLabel = 15029,
  MediumText = 15030,
  MiddleColor = 15031,
  MiddleImage = 15032,
  MiddleLabel = 15033,
  MiddleText = 15034,
  Name = 15035,
  OtherAudio = 15036,
  OtherColor = 15037,
  OtherEffect = 15038,
  OtherImage = 15039,
  OtherModel3D = 15087,
  OtherLabel = 15040,
  OtherSound = 15041,
  OtherText = 15042,
  OtherURL = 15043,
  OtherVideo = 15044,
  PrimaryAudio = 15045,
  PrimaryColor = 15046,
  PrimaryEffect = 15047,
  PrimaryImage = 15048,
  PrimaryModel3D = 15088,
  PrimaryLabel = 15049,
  PrimarySound = 15050,
  PrimaryText = 15051,
  PrimaryURL = 15052,
  PrimaryVideo = 15053,
  SecondaryAudio = 15054,
  SecondaryColor = 15055,
  SecondaryEffect = 15056,
  SecondaryImage = 15057,
  SecondaryModel3D = 15089,
  SecondaryLabel = 15058,
  SecondarySound = 15059,
  SecondaryText = 15060,
  SecondaryURL = 15061,
  SecondaryVideo = 15062,
  SmallImage = 15063,
  SmallLabel = 15064,
  SmallText = 15065,
  Sound = 15066,
  StartImage = 15067,
  StartText = 15068,
  Subtitle = 15069,
  TertiaryAudio = 15070,
  TertiaryColor = 15071,
  TertiaryEffect = 15072,
  TertiaryImage = 15073,
  TertiaryModel3D = 15084,
  TertiaryLabel = 15074,
  TertiarySound = 15075,
  TertiaryText = 15076,
  TertiaryURL = 15077,
  TertiaryVideo = 15078,
  Title = 15079,
  TopColor = 15080,
  TopImage = 15081,
  TopText = 15082,
  Username = 15083,

  // Custom general purpose tags (values between 20000-30000)
  CustomMin = 20000,
  Action = 20100,
  Active = 20200,
  Age = 20300,
  Alternate = 20400,
  AlternateAction = 20500,
  AlternateButton = 20600,
  AlternateDate = 20700,
  AlternateField = 20800,
  AlternateFile = 20900,
  Animate = 21000,
  AnimationCurve = 21100,
  AspectRatio = 21200,
  Audience = 21300,
  Bottom = 21400,
  BottomButton = 21500,
  BottomField = 21600,
  Button = 21700,
  Comment = 21800,
  Data = 21900,
  Date = 22000,
  Disabled = 22100,
  DurationTag = 22200,
  Enabled = 22300,
  End = 22400,
  EndAction = 22500,
  EndDate = 22600,
  Epoch = 22700,
  Featured = 22800,
  Field = 22900,
  File = 23000,
  Footer = 23100,
  Header = 23200,
  Hidden = 23300,
  Highlighted = 23400,
  Inactive = 23500,
  Jump = 23600,
  Large = 23700,
  LargeButton = 23800,
  Likes = 23900,
  Location = 24000,
  LoopIndex = 24100,
  Medium = 24200,
  MediumButton = 24300,
  Middle = 24400,
  MiddleButton = 24500,
  MiddleField = 24600,
  Other = 24700,
  OtherAction = 24800,
  OtherButton = 24900,
  OtherDate = 25000,
  OtherField = 25100,
  OtherFile = 25200,
  Pause = 25300,
  Percent = 25400,
  Post = 25500,
  Primary = 25600,
  PrimaryAction = 25700,
  PrimaryButton = 25800,
  PrimaryDate = 25900,
  PrimaryField = 26000,
  PrimaryFile = 26100,
  Profile = 26200,
  Progress = 26300,
  Range = 26400,
  Reaction = 26500,
  ScrollPosition = 26600,
  Secondary = 26700,
  SecondaryAction = 26800,
  SecondaryButton = 26900,
  SecondaryDate = 27000,
  SecondaryField = 27100,
  SecondaryFile = 27200,
  Selected = 27300,
  Skip = 27400,
  Small = 27500,
  SmallButton = 27600,
  Source = 27700,
  Speed = 27800,
  Start = 27900,
  StartAction = 28000,
  StartDate = 28100,
  Status = 28200,
  Stop = 28300,
  Style = 28400,
  Tertiary = 28500,
  TertiaryAction = 28600,
  TertiaryButton = 28700,
  TertiaryDate = 28800,
  TertiaryField = 28900,
  TertiaryFile = 29000,
  Timestamp = 29100,
  Top = 29200,
  TopButton = 29300,
  TopField = 29400,
  CustomMax = 29999,

  // Max
  Max = 50000,
};

enum VideoOutputPortTags : PortTag {
  CurrentTime = 1001,
  Duration = 1002,
  NaturalSize = 1004,
  AudioMetering = 1005,
};

enum TextInputLayerOutputPortTags : PortTag {
  Editing = 1000,
  TextOutput = 1001,
  EnterPressed = 1002,
};

enum TextInputInfoOutputPortTags : PortTag {
  InfoEditing = 1001,
  InfoInputKeyboardType = 1002,
};

enum KeyboardInfoOutputPortTags : PortTag {
  InfoKeyboardType = 1002,
  InfoKeyboardTheme = 1003,
  InfoKeyboardHeight = 1004,
  InfoKeyboardFakeTap = 1005,
  InfoKeyboardProgress = 1006,
};

enum LayerInfoOutputPortTags : PortTag {
  LayerSize = 1001,
  LayerAnchor = 1002,
  LayerScale = 1003,
  LayerParent = 1004,
  LayerEnabled = 1005,
  LayerPosition = 1006,
};
} // namespace LayerPorts

const PortTag UnreferencedPortTag = 0;

struct LayerPortInfo {
  LayerPorts::LayerPortTag tag = LayerPorts::LayerPortTag::Enable;
  TypeInfo typeInfo = {};
  std::string displayName = {};
  std::string uniqueName = {};
};

TypeInfo typeInfoForLayerPort(LayerPorts::LayerPortTag tag);

const std::vector<std::string> defaultEnumOptionsForTypeInfo(
    const TypeInfo& info);

LayerPortInfo infoForLayerPort(LayerPorts::LayerPortTag tag);

const boost::bimap<LayerPorts::LayerPortTag, std::string>&
layerPortUniqueNamesMap();

bool layerPortIsCustomTag(LayerPorts::LayerPortTag tag);
} // namespace diamond::engine
