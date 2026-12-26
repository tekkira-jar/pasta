
// ================================================================================
// Telegram community:
// Bot: @imguisource_bot
// ImGui Source: @ImGui_Source_FIXNEY
// shit src 🧨: @il2cpp_src
// ================================================================================

// Health bar.
//
// Kept in its own file because it is a self-contained piece of geometry: given
// where a player's box is, it appends the bar for that player to a path and
// colours it. Nothing here reads game memory, so it can be changed without
// reasoning about the rest of the draw pass.
//
// Geometry taken from the working old source (oldsrc/esp/drawing_view/esp.mm:
// 885-922) - the 5 pt gap to the left of the box and the bar growing from the
// feet up.
//
// Colour is the old source's green, nothing else. There was a health-driven
// ramp here after the shape of Axiom's min/max colours, but it read as a
// decoration rather than a readout and was taken back out.

#import <UIKit/UIKit.h>

// Full height of a box means 100 HP. The old source divides by this, and a
// player above it draws past the top of the box rather than clipping at it.
static const float kHfsMaxHp = 100.0f;

// How far to the left of the box the bar sits.
static const CGFloat kHfsGap = 5.0;

// Полоса всегда одного цвета: зелёная 0,1,0 на 0.8 - ровно как в рабочем
// старом исходнике (oldsrc esp.mm:204). Цвет по HP был убран по просьбе;
// принимать hpVal здесь незачем, и подпись выше о том, чем рисует Axiom,
// тоже удалена.
static UIColor *HfsBarColor(void) {
    return [UIColor colorWithRed:0.0f green:1.0f blue:0.0f alpha:0.8f];
}

// Bar geometry for one player, filled in so the caller can hand the points
// straight to a shape layer of its own.
//
//   boxX   - LEFT edge of the box; the bar goes 5 pt further left
//   footY  - screen y of the feet (the bar's bottom)
//   boxH   - screen height of the box (the bar's full scale)
//   hpVal  - 0..100
// Returns NO if the bar would be nothing worth drawing: a dead or unreadable
// player, or a box with no height. Both would only be a zero-length line
// sitting on top of the outline.
BOOL HfsBarGeom(CGFloat boxX, CGFloat footY, CGFloat boxH, int hpVal,
                CGFloat *outX1, CGFloat *outY1, CGFloat *outX2, CGFloat *outY2) {
    if (hpVal <= 0 || boxH <= 0.0) return NO;

    float pct = (float)hpVal / kHfsMaxHp;
    if (pct > 1.0f) pct = 1.0f;

    CGFloat barX = boxX - kHfsGap;
    CGFloat barTopY = footY - (boxH * pct);

    *outX1 = barX; *outY1 = footY;
    *outX2 = barX; *outY2 = barTopY;
    return YES;
}

// Stroke colour for a bar. The same green for everyone.
UIColor *HfsBarStrokeColor(void) {
    return HfsBarColor();
}
// ---- Box style geometry ----------------------------------------------------
//
// Split out of the draw pass so the style table lives with the rest of the
// geometry rather than inline in a 400-line draw function.

typedef struct {
    BOOL ticks;   // short corner marks, nothing joining them
    BOOL corner;  // L-shaped corners
} HfsBoxStyle;

void HfsAppendBox2D(UIBezierPath *p, CGRect r, HfsBoxStyle st) {
    if (!p) return;
    CGFloat x0 = r.origin.x, y0 = r.origin.y;
    CGFloat x1 = r.origin.x + r.size.width, y1 = r.origin.y + r.size.height;
    CGFloat bw = r.size.width, bh = r.size.height;

    if (st.ticks) {
        // Только засечки по углам: видно, где противник, но он не обводится
        // сплошной рамкой.
        CGFloat tx = bw * 0.16f, ty = bh * 0.10f;
        [p moveToPoint:CGPointMake(x0, y0 + ty)];
        [p addLineToPoint:CGPointMake(x0, y0)];
        [p addLineToPoint:CGPointMake(x0 + tx, y0)];
        [p moveToPoint:CGPointMake(x1 - tx, y0)];
        [p addLineToPoint:CGPointMake(x1, y0)];
        [p addLineToPoint:CGPointMake(x1, y0 + ty)];
        [p moveToPoint:CGPointMake(x1, y1 - ty)];
        [p addLineToPoint:CGPointMake(x1, y1)];
        [p addLineToPoint:CGPointMake(x1 - tx, y1)];
        [p moveToPoint:CGPointMake(x0 + tx, y1)];
        [p addLineToPoint:CGPointMake(x0, y1)];
        [p addLineToPoint:CGPointMake(x0, y1 - ty)];
        return;
    }

    if (st.corner) {
        CGFloat cw = bw / 4.0f, ch = bh / 4.0f;
        [p moveToPoint:CGPointMake(x0, y0 + ch)];
        [p addLineToPoint:CGPointMake(x0, y0)];
        [p addLineToPoint:CGPointMake(x0 + cw, y0)];
        [p moveToPoint:CGPointMake(x1 - cw, y0)];
        [p addLineToPoint:CGPointMake(x1, y0)];
        [p addLineToPoint:CGPointMake(x1, y0 + ch)];
        [p moveToPoint:CGPointMake(x1, y1 - ch)];
        [p addLineToPoint:CGPointMake(x1, y1)];
        [p addLineToPoint:CGPointMake(x1 - cw, y1)];
        [p moveToPoint:CGPointMake(x0 + cw, y1)];
        [p addLineToPoint:CGPointMake(x0, y1)];
        [p addLineToPoint:CGPointMake(x0, y1 - ch)];
        return;
    }

    [p appendPath:[UIBezierPath bezierPathWithRect:r]];
}
