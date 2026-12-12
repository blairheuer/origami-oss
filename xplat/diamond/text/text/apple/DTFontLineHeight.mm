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

#import "DTFontLineHeight.h"

#import <Common/DPlatforms.h>
#import <Log/DLog.h>

#import "DTParseFont.h"

static const NSInteger kDTFontLineHeightMinimumComputedFontSize = 0;
static const NSInteger kDTFontLineHeightMaximumComputedFontSize = 120;

#pragma mark - Lookups

static CGFloat _DTFontLineHeight_Default(CGFloat size) {
  // Line heights seem to vary from 1.16 to 1.25 times font size, so use the
  // upper limit as a reasonable default to avoid cross platform computation
  // issues.
  return 1.25 * size;
}

static CGFloat _DTFontLineHeightUsingLookupFunction(
    CGFloat size,
    CGFloat (*lookup)(NSInteger)) {
  // If less than the minimum computed font size then just return zero.
  if (size < kDTFontLineHeightMinimumComputedFontSize) {
    return 0;
  }

  // If above the maximum, then we want to extrapolate from the last computed
  // line height for continuity.
  if (size > kDTFontLineHeightMaximumComputedFontSize) {
    CGFloat maxComputedLineHeight =
        lookup(kDTFontLineHeightMaximumComputedFontSize);
    return maxComputedLineHeight +
        _DTFontLineHeight_Default(
               ceil(size - kDTFontLineHeightMaximumComputedFontSize));
  }

  // We compute for integer values, so if size is an integer, use lookup
  // directly.
  CGFloat sizeFloored = floor(size);
  if (sizeFloored == size) {
    return lookup(size);
  }

  // If not an integer, then round up to the next integer and use that value. We
  // do not want to interpolate because our cache hit rate would drop to zero
  // and performance would suffer.
  return lookup(ceil(size));
}

#pragma mark - Computed Lookup Tables

static CGFloat _DTFontLineHeight_Roboto_OSX(NSInteger size) {
  switch (size) {
    default:
      return 0;
    case 1:
      return 1;
    case 2:
      return 2;
    case 3:
      return 4;
    case 4:
      return 5;
    case 5:
      return 6;
    case 6:
      return 7;
    case 7:
      return 8;
    case 8:
      return 9;
    case 9:
      return 10;
    case 10:
      return 11;
    case 11:
      return 13;
    case 12:
      return 14;
    case 13:
      return 15;
    case 14:
      return 16;
    case 15:
      return 18;
    case 16:
      return 19;
    case 17:
      return 20;
    case 18:
      return 21;
    case 19:
      return 23;
    case 20:
      return 24;
    case 21:
      return 24;
    case 22:
      return 25;
    case 23:
      return 27;
    case 24:
      return 28;
    case 25:
      return 29;
    case 26:
      return 30;
    case 27:
      return 32;
    case 28:
      return 33;
    case 29:
      return 34;
    case 30:
      return 35;
    case 31:
      return 37;
    case 32:
      return 38;
    case 33:
      return 39;
    case 34:
      return 40;
    case 35:
      return 41;
    case 36:
      return 42;
    case 37:
      return 43;
    case 38:
      return 44;
    case 39:
      return 46;
    case 40:
      return 47;
    case 41:
      return 48;
    case 42:
      return 49;
    case 43:
      return 50;
    case 44:
      return 52;
    case 45:
      return 53;
    case 46:
      return 54;
    case 47:
      return 55;
    case 48:
      return 57;
    case 49:
      return 57;
    case 50:
      return 58;
    case 51:
      return 59;
    case 52:
      return 61;
    case 53:
      return 62;
    case 54:
      return 63;
    case 55:
      return 64;
    case 56:
      return 66;
    case 57:
      return 67;
    case 58:
      return 68;
    case 59:
      return 69;
    case 60:
      return 71;
    case 61:
      return 72;
    case 62:
      return 73;
    case 63:
      return 73;
    case 64:
      return 75;
    case 65:
      return 76;
    case 66:
      return 77;
    case 67:
      return 78;
    case 68:
      return 80;
    case 69:
      return 81;
    case 70:
      return 82;
    case 71:
      return 83;
    case 72:
      return 85;
    case 73:
      return 86;
    case 74:
      return 87;
    case 75:
      return 88;
    case 76:
      return 90;
    case 77:
      return 90;
    case 78:
      return 91;
    case 79:
      return 92;
    case 80:
      return 94;
    case 81:
      return 95;
    case 82:
      return 96;
    case 83:
      return 97;
    case 84:
      return 99;
    case 85:
      return 100;
    case 86:
      return 101;
    case 87:
      return 102;
    case 88:
      return 103;
    case 89:
      return 105;
    case 90:
      return 105;
    case 91:
      return 106;
    case 92:
      return 107;
    case 93:
      return 109;
    case 94:
      return 110;
    case 95:
      return 111;
    case 96:
      return 112;
    case 97:
      return 114;
    case 98:
      return 115;
    case 99:
      return 116;
    case 100:
      return 117;
    case 101:
      return 119;
    case 102:
      return 120;
    case 103:
      return 121;
    case 104:
      return 121;
    case 105:
      return 123;
    case 106:
      return 124;
    case 107:
      return 125;
    case 108:
      return 126;
    case 109:
      return 128;
    case 110:
      return 129;
    case 111:
      return 130;
    case 112:
      return 131;
    case 113:
      return 133;
    case 114:
      return 134;
    case 115:
      return 135;
    case 116:
      return 136;
    case 117:
      return 138;
    case 118:
      return 138;
    case 119:
      return 139;
    case 120:
      return 140;
  }
}

static CGFloat _DTFontLineHeight_Roboto_Android(NSInteger size) {
  switch (size) {
    default:
      return 0;
    case 1:
      return 1;
    case 2:
      return 2;
    case 3:
      return 4;
    case 4:
      return 5;
    case 5:
      return 6;
    case 6:
      return 7;
    case 7:
      return 8;
    case 8:
      return 9;
    case 9:
      return 11;
    case 10:
      return 12;
    case 11:
      return 13;
    case 12:
      return 14;
    case 13:
      return 15;
    case 14:
      return 16;
    case 15:
      return 18;
    case 16:
      return 19;
    case 17:
      return 20;
    case 18:
      return 21;
    case 19:
      return 22;
    case 20:
      return 24;
    case 21:
      return 25;
    case 22:
      return 26;
    case 23:
      return 27;
    case 24:
      return 28;
    case 25:
      return 29;
    case 26:
      return 31;
    case 27:
      return 32;
    case 28:
      return 33;
    case 29:
      return 34;
    case 30:
      return 35;
    case 31:
      return 37;
    case 32:
      return 38;
    case 33:
      return 39;
    case 34:
      return 40;
    case 35:
      return 41;
    case 36:
      return 42;
    case 37:
      return 44;
    case 38:
      return 45;
    case 39:
      return 46;
    case 40:
      return 47;
    case 41:
      return 48;
    case 42:
      return 49;
    case 43:
      return 51;
    case 44:
      return 52;
    case 45:
      return 53;
    case 46:
      return 54;
    case 47:
      return 55;
    case 48:
      return 57;
    case 49:
      return 58;
    case 50:
      return 59;
    case 51:
      return 60;
    case 52:
      return 61;
    case 53:
      return 62;
    case 54:
      return 64;
    case 55:
      return 65;
    case 56:
      return 66;
    case 57:
      return 67;
    case 58:
      return 68;
    case 59:
      return 69;
    case 60:
      return 71;
    case 61:
      return 72;
    case 62:
      return 73;
    case 63:
      return 74;
    case 64:
      return 75;
    case 65:
      return 77;
    case 66:
      return 78;
    case 67:
      return 79;
    case 68:
      return 80;
    case 69:
      return 81;
    case 70:
      return 82;
    case 71:
      return 84;
    case 72:
      return 85;
    case 73:
      return 86;
    case 74:
      return 87;
    case 75:
      return 88;
    case 76:
      return 90;
    case 77:
      return 91;
    case 78:
      return 92;
    case 79:
      return 93;
    case 80:
      return 94;
    case 81:
      return 95;
    case 82:
      return 97;
    case 83:
      return 98;
    case 84:
      return 99;
    case 85:
      return 100;
    case 86:
      return 101;
    case 87:
      return 102;
    case 88:
      return 104;
    case 89:
      return 105;
    case 90:
      return 106;
    case 91:
      return 107;
    case 92:
      return 108;
    case 93:
      return 110;
    case 94:
      return 111;
    case 95:
      return 112;
    case 96:
      return 113;
    case 97:
      return 114;
    case 98:
      return 115;
    case 99:
      return 117;
    case 100:
      return 118;
    case 101:
      return 119;
    case 102:
      return 120;
    case 103:
      return 121;
    case 104:
      return 122;
    case 105:
      return 124;
    case 106:
      return 125;
    case 107:
      return 126;
    case 108:
      return 127;
    case 109:
      return 128;
    case 110:
      return 130;
    case 111:
      return 131;
    case 112:
      return 132;
    case 113:
      return 133;
    case 114:
      return 134;
    case 115:
      return 135;
    case 116:
      return 137;
    case 117:
      return 138;
    case 118:
      return 139;
    case 119:
      return 140;
    case 120:
      return 141;
  }
}

static CGFloat _DTFontLineHeight_SegoeUI_OSX(NSInteger size) {
  switch (size) {
    default:
      return 0;
    case 1:
      return 1;
    case 2:
      return 3;
    case 3:
      return 4;
    case 4:
      return 5;
    case 5:
      return 6;
    case 6:
      return 8;
    case 7:
      return 10;
    case 8:
      return 11;
    case 9:
      return 12;
    case 10:
      return 14;
    case 11:
      return 15;
    case 12:
      return 16;
    case 13:
      return 17;
    case 14:
      return 19;
    case 15:
      return 20;
    case 16:
      return 21;
    case 17:
      return 22;
    case 18:
      return 24;
    case 19:
      return 26;
    case 20:
      return 27;
    case 21:
      return 28;
    case 22:
      return 30;
    case 23:
      return 31;
    case 24:
      return 32;
    case 25:
      return 33;
    case 26:
      return 35;
    case 27:
      return 36;
    case 28:
      return 37;
    case 29:
      return 38;
    case 30:
      return 40;
    case 31:
      return 41;
    case 32:
      return 43;
    case 33:
      return 44;
    case 34:
      return 46;
    case 35:
      return 47;
    case 36:
      return 48;
    case 37:
      return 49;
    case 38:
      return 51;
    case 39:
      return 52;
    case 40:
      return 53;
    case 41:
      return 54;
    case 42:
      return 56;
    case 43:
      return 57;
    case 44:
      return 58;
    case 45:
      return 60;
    case 46:
      return 62;
    case 47:
      return 63;
    case 48:
      return 64;
    case 49:
      return 65;
    case 50:
      return 67;
    case 51:
      return 68;
    case 52:
      return 69;
    case 53:
      return 70;
    case 54:
      return 72;
    case 55:
      return 73;
    case 56:
      return 74;
    case 57:
      return 76;
    case 58:
      return 78;
    case 59:
      return 79;
    case 60:
      return 80;
    case 61:
      return 81;
    case 62:
      return 83;
    case 63:
      return 84;
    case 64:
      return 85;
    case 65:
      return 86;
    case 66:
      return 88;
    case 67:
      return 89;
    case 68:
      return 90;
    case 69:
      return 91;
    case 70:
      return 94;
    case 71:
      return 95;
    case 72:
      return 96;
    case 73:
      return 97;
    case 74:
      return 99;
    case 75:
      return 100;
    case 76:
      return 101;
    case 77:
      return 102;
    case 78:
      return 104;
    case 79:
      return 105;
    case 80:
      return 106;
    case 81:
      return 107;
    case 82:
      return 109;
    case 83:
      return 111;
    case 84:
      return 112;
    case 85:
      return 113;
    case 86:
      return 115;
    case 87:
      return 116;
    case 88:
      return 117;
    case 89:
      return 118;
    case 90:
      return 120;
    case 91:
      return 121;
    case 92:
      return 122;
    case 93:
      return 123;
    case 94:
      return 125;
    case 95:
      return 127;
    case 96:
      return 128;
    case 97:
      return 129;
    case 98:
      return 131;
    case 99:
      return 132;
    case 100:
      return 133;
    case 101:
      return 134;
    case 102:
      return 136;
    case 103:
      return 137;
    case 104:
      return 138;
    case 105:
      return 139;
    case 106:
      return 141;
    case 107:
      return 142;
    case 108:
      return 144;
    case 109:
      return 145;
    case 110:
      return 147;
    case 111:
      return 148;
    case 112:
      return 149;
    case 113:
      return 150;
    case 114:
      return 152;
    case 115:
      return 153;
    case 116:
      return 154;
    case 117:
      return 155;
    case 118:
      return 157;
    case 119:
      return 158;
    case 120:
      return 159;
  }
}

static CGFloat _DTFontLineHeight_SFUI_iOS(NSInteger size) {
  switch (size) {
    default:
      return 0;
    case 1:
      return 1;
    case 2:
      return 2;
    case 3:
      return 4;
    case 4:
      return 5;
    case 5:
      return 6;
    case 6:
      return 7;
    case 7:
      return 8;
    case 8:
      return 10;
    case 9:
      return 11;
    case 10:
      return 12;
    case 11:
      return 13;
    case 12:
      return 14;
    case 13:
      return 16;
    case 14:
      return 17;
    case 15:
      return 18;
    case 16:
      return 19;
    case 17:
      return 20;
    case 18:
      return 21;
    case 19:
      return 23;
    case 20:
      return 24;
    case 21:
      return 25;
    case 22:
      return 26;
    case 23:
      return 27;
    case 24:
      return 29;
    case 25:
      return 30;
    case 26:
      return 31;
    case 27:
      return 32;
    case 28:
      return 33;
    case 29:
      return 35;
    case 30:
      return 36;
    case 31:
      return 37;
    case 32:
      return 38;
    case 33:
      return 39;
    case 34:
      return 41;
    case 35:
      return 42;
    case 36:
      return 43;
    case 37:
      return 44;
    case 38:
      return 45;
    case 39:
      return 47;
    case 40:
      return 48;
    case 41:
      return 49;
    case 42:
      return 50;
    case 43:
      return 51;
    case 44:
      return 53;
    case 45:
      return 54;
    case 46:
      return 55;
    case 47:
      return 56;
    case 48:
      return 57;
    case 49:
      return 58;
    case 50:
      return 60;
    case 51:
      return 61;
    case 52:
      return 62;
    case 53:
      return 63;
    case 54:
      return 64;
    case 55:
      return 66;
    case 56:
      return 67;
    case 57:
      return 68;
    case 58:
      return 69;
    case 59:
      return 70;
    case 60:
      return 72;
    case 61:
      return 73;
    case 62:
      return 74;
    case 63:
      return 75;
    case 64:
      return 76;
    case 65:
      return 78;
    case 66:
      return 79;
    case 67:
      return 80;
    case 68:
      return 81;
    case 69:
      return 82;
    case 70:
      return 84;
    case 71:
      return 85;
    case 72:
      return 86;
    case 73:
      return 87;
    case 74:
      return 88;
    case 75:
      return 90;
    case 76:
      return 91;
    case 77:
      return 92;
    case 78:
      return 93;
    case 79:
      return 94;
    case 80:
      return 95;
    case 81:
      return 97;
    case 82:
      return 98;
    case 83:
      return 99;
    case 84:
      return 100;
    case 85:
      return 101;
    case 86:
      return 103;
    case 87:
      return 104;
    case 88:
      return 105;
    case 89:
      return 106;
    case 90:
      return 107;
    case 91:
      return 109;
    case 92:
      return 110;
    case 93:
      return 111;
    case 94:
      return 112;
    case 95:
      return 113;
    case 96:
      return 115;
    case 97:
      return 116;
    case 98:
      return 117;
    case 99:
      return 118;
    case 100:
      return 119;
    case 101:
      return 121;
    case 102:
      return 122;
    case 103:
      return 123;
    case 104:
      return 124;
    case 105:
      return 125;
    case 106:
      return 126;
    case 107:
      return 128;
    case 108:
      return 129;
    case 109:
      return 130;
    case 110:
      return 131;
    case 111:
      return 132;
    case 112:
      return 134;
    case 113:
      return 135;
    case 114:
      return 136;
    case 115:
      return 137;
    case 116:
      return 138;
    case 117:
      return 140;
    case 118:
      return 141;
    case 119:
      return 142;
    case 120:
      return 143;
  }
}

static CGFloat _DTFontLineHeight_SFUI_OSX(NSInteger size) {
  switch (size) {
    default:
      return 0;
    case 1:
      return 1;
    case 2:
      return 2;
    case 3:
      return 4;
    case 4:
      return 5;
    case 5:
      return 6;
    case 6:
      return 7;
    case 7:
      return 9;
    case 8:
      return 10;
    case 9:
      return 11;
    case 10:
      return 12;
    case 11:
      return 13;
    case 12:
      return 14;
    case 13:
      return 15;
    case 14:
      return 16;
    case 15:
      return 18;
    case 16:
      return 19;
    case 17:
      return 20;
    case 18:
      return 21;
    case 19:
      return 23;
    case 20:
      return 24;
    case 21:
      return 25;
    case 22:
      return 26;
    case 23:
      return 28;
    case 24:
      return 29;
    case 25:
      return 30;
    case 26:
      return 31;
    case 27:
      return 33;
    case 28:
      return 34;
    case 29:
      return 35;
    case 30:
      return 36;
    case 31:
      return 37;
    case 32:
      return 38;
    case 33:
      return 39;
    case 34:
      return 40;
    case 35:
      return 41;
    case 36:
      return 43;
    case 37:
      return 44;
    case 38:
      return 45;
    case 39:
      return 46;
    case 40:
      return 48;
    case 41:
      return 49;
    case 42:
      return 50;
    case 43:
      return 51;
    case 44:
      return 53;
    case 45:
      return 54;
    case 46:
      return 55;
    case 47:
      return 56;
    case 48:
      return 58;
    case 49:
      return 59;
    case 50:
      return 60;
    case 51:
      return 61;
    case 52:
      return 63;
    case 53:
      return 63;
    case 54:
      return 64;
    case 55:
      return 65;
    case 56:
      return 67;
    case 57:
      return 68;
    case 58:
      return 69;
    case 59:
      return 70;
    case 60:
      return 71;
    case 61:
      return 73;
    case 62:
      return 74;
    case 63:
      return 75;
    case 64:
      return 76;
    case 65:
      return 78;
    case 66:
      return 79;
    case 67:
      return 80;
    case 68:
      return 81;
    case 69:
      return 83;
    case 70:
      return 84;
    case 71:
      return 85;
    case 72:
      return 86;
    case 73:
      return 88;
    case 74:
      return 88;
    case 75:
      return 89;
    case 76:
      return 90;
    case 77:
      return 92;
    case 78:
      return 93;
    case 79:
      return 94;
    case 80:
      return 95;
    case 81:
      return 97;
    case 82:
      return 98;
    case 83:
      return 99;
    case 84:
      return 100;
    case 85:
      return 102;
    case 86:
      return 103;
    case 87:
      return 104;
    case 88:
      return 105;
    case 89:
      return 106;
    case 90:
      return 108;
    case 91:
      return 109;
    case 92:
      return 110;
    case 93:
      return 111;
    case 94:
      return 113;
    case 95:
      return 113;
    case 96:
      return 114;
    case 97:
      return 115;
    case 98:
      return 117;
    case 99:
      return 118;
    case 100:
      return 119;
    case 101:
      return 120;
    case 102:
      return 122;
    case 103:
      return 123;
    case 104:
      return 124;
    case 105:
      return 125;
    case 106:
      return 127;
    case 107:
      return 128;
    case 108:
      return 129;
    case 109:
      return 130;
    case 110:
      return 132;
    case 111:
      return 133;
    case 112:
      return 134;
    case 113:
      return 135;
    case 114:
      return 136;
    case 115:
      return 137;
    case 116:
      return 138;
    case 117:
      return 139;
    case 118:
      return 140;
    case 119:
      return 142;
    case 120:
      return 143;
  }
}

#pragma mark - Compute

static NSString* _DTFontFamilyFromName(
    NSString* fontName,
    NSString* platformName) {
  NSString* fontFamily = fontName;
  NSArray* components = [fontName componentsSeparatedByString:@"-"];
  if (components.count == 2) {
    fontFamily = components[0];
  }
  if ([fontFamily isEqualToString:@"System"]) {
    if ([platformName isEqualToString:DRPlatformAndroid]) {
      fontFamily = @"Roboto";
    } else { // iOS/macOS/other
      fontFamily = @"SFUI";
    }
  } else if (
      [fontFamily isEqualToString:@"SFUIDisplay"] ||
      [fontFamily isEqualToString:@"SFUIText"]) {
    fontFamily = @"SFUI";
  }
  return fontFamily;
}

D_EXTERN CGFloat
DTFontLineHeight(NSString* fontName, CGFloat size, NSString* platformName) {
  // Avoid computing and caching size zero since it is always line height of
  // zero.
  if (size == 0) {
    return 0;
  }

  // Ignore the provided platform, since it is not consistent and just force to
  // iOS for now.
  platformName = DRPlatformiOS;

  static NSCache* cache;
  if (!cache) {
    cache = [[NSCache alloc] init];
    cache.countLimit = 255;
  }

  id key = @[ fontName, @(ceil(size)), platformName ];
  NSNumber* lineHeightObject = [cache objectForKey:key];
  if (lineHeightObject) {
    return [lineHeightObject floatValue];
  }

  NSString* fontFamily = _DTFontFamilyFromName(fontName, platformName);

  BOOL platformIsOSX = [platformName isEqualToString:DRPlatformOSX];

  CGFloat lineHeight = 0;
  if ([fontFamily isEqualToString:@"SFUI"]) {
    if (platformIsOSX) {
      lineHeight = _DTFontLineHeightUsingLookupFunction(
          size, &_DTFontLineHeight_SFUI_OSX);
    } else { // platformIsIOS or other
      lineHeight = _DTFontLineHeightUsingLookupFunction(
          size, &_DTFontLineHeight_SFUI_iOS);
    }
  } else if ([fontFamily isEqualToString:@"SegoeUI"]) {
    lineHeight = _DTFontLineHeightUsingLookupFunction(
        size, &_DTFontLineHeight_SegoeUI_OSX);
  } else if ([fontFamily isEqualToString:@"Roboto"]) {
    if (platformIsOSX) {
      lineHeight = _DTFontLineHeightUsingLookupFunction(
          size, &_DTFontLineHeight_Roboto_OSX);
    } else { // platformIsAndroid or other
      lineHeight = _DTFontLineHeightUsingLookupFunction(
          size, &_DTFontLineHeight_Roboto_Android);
    }
  } else {
    lineHeight = _DTFontLineHeight_Default(size);
  }

  [cache setObject:@(lineHeight) forKey:key];
  return lineHeight;
}

#pragma mark - Debug Compute

#if DEBUG
// Debug function to generate the lookup tables for font size to default line
// heights.
D_EXTERN void DTFontLineHeightComputeLookupTable(
    NSString* fontName,
    NSString* platformName) {
#if TARGET_OS_OSX
  NSLayoutManager* layoutManager = [[NSLayoutManager alloc] init];
#endif

  NSMutableString* result = [[NSMutableString alloc] init];
  [result appendString:@"static CGFloat _DTFontLineHeight_"];
  [result appendString:[_DTFontFamilyFromName(fontName, platformName)
                           stringByReplacingOccurrencesOfString:@" "
                                                     withString:@""]];
  [result appendString:@"_"];
  [result appendString:[platformName stringByReplacingOccurrencesOfString:@" "
                                                               withString:@""]];
  [result appendString:@"(NSInteger size) {\n"];

  [result appendString:@"  switch(size) {\n"];

  for (NSInteger size = kDTFontLineHeightMinimumComputedFontSize;
       size <= kDTFontLineHeightMaximumComputedFontSize;
       size++) {
    if (size == 0) {
      // When you specify a font size of 0, we get back a standard font size,
      // which throws off the line height, so just hard code this case.
      [result appendString:@"    default: return 0;\n"];
      continue;
    }

    DRFont* font = [DRFont fontWithName:fontName size:size];
#if TARGET_OS_OSX
    CGFloat lineHeight = [layoutManager defaultLineHeightForFont:font];
#else
    CGFloat lineHeight = font.lineHeight;
#endif

    [result
        appendString:[NSString stringWithFormat:@"    case %ld: return %0.f;\n",
                                                (long)size,
                                                lineHeight]];
  }

  [result appendString:@"  }\n"];
  [result appendString:@"}\n"];

  DCLogDebug(@"\n\n%@\n\n", [result copy]);
}

#endif
