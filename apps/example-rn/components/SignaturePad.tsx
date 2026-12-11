import { PdfDocument, PdfRenderer } from '@doko/react-native-pdf-editor';
import { File, Paths } from 'expo-file-system';
import { Button } from 'heroui-native';
import { useMemo, useRef, useState } from 'react';
import {
  Modal,
  PanResponder,
  Text,
  View,
  useWindowDimensions,
} from 'react-native';
import Svg, { Path } from 'react-native-svg';

const CANVAS_HEIGHT = 220;
const CANVAS_PADDING = 24;
const SHEET_PADDING = 16;

interface Point {
  x: number;
  y: number;
}

export interface SignaturePadProps {
  visible: boolean;
  onCancel: () => void;
  /** Base64 PNG (no data URL prefix), ink over a white background. */
  onDone: (base64Png: string) => void;
}

function strokeToSvgPath(points: Point[]): string {
  if (points.length === 0) return '';
  return points
    .map(
      (p, idx) => `${idx === 0 ? 'M' : 'L'} ${p.x.toFixed(1)} ${p.y.toFixed(1)}`
    )
    .join(' ');
}

export function SignaturePad({ visible, onCancel, onDone }: SignaturePadProps) {
  const { width: windowWidth } = useWindowDimensions();
  const canvasWidth = Math.max(
    200,
    windowWidth - (CANVAS_PADDING + SHEET_PADDING) * 2
  );
  const [strokes, setStrokes] = useState<Point[][]>([]);
  const [isCapturing, setIsCapturing] = useState(false);
  const activeStrokeRef = useRef<Point[]>([]);

  const panResponder = useMemo(
    () =>
      PanResponder.create({
        onStartShouldSetPanResponder: () => true,
        onMoveShouldSetPanResponder: () => true,
        onPanResponderGrant: (evt) => {
          const { locationX, locationY } = evt.nativeEvent;
          const nextStroke = [{ x: locationX, y: locationY }];
          activeStrokeRef.current = nextStroke;
          setStrokes((prev) => [...prev, nextStroke]);
        },
        onPanResponderMove: (evt) => {
          const { locationX, locationY } = evt.nativeEvent;
          const updated = [
            ...activeStrokeRef.current,
            { x: locationX, y: locationY },
          ];
          activeStrokeRef.current = updated;
          setStrokes((prev) => [...prev.slice(0, -1), updated]);
        },
        onPanResponderRelease: () => {
          activeStrokeRef.current = [];
        },
      }),
    []
  );

  const isEmpty = strokes.length === 0;

  const handleClear = () => {
    activeStrokeRef.current = [];
    setStrokes([]);
  };

  const handleCancel = () => {
    handleClear();
    onCancel();
  };

  const handleDone = async () => {
    if (isEmpty || isCapturing) return;
    setIsCapturing(true);
    try {
      const pdfFile = new File(Paths.cache, `sig-pad-${Date.now()}.pdf`);
      const pngFile = new File(Paths.cache, `sig-pad-${Date.now()}.png`);
      const pdfPath = pdfFile.uri.replace(/^file:\/\//, '');
      const pngPath = pngFile.uri.replace(/^file:\/\//, '');

      const doc = PdfDocument.create();
      const page = doc.createPage(canvasWidth, CANVAS_HEIGHT);
      const painter = page.createPainter();
      painter.setStrokingColorRGB(0.08, 0.14, 0.32);

      for (const stroke of strokes) {
        for (let i = 1; i < stroke.length; i += 1) {
          const prev = stroke[i - 1]!;
          const curr = stroke[i]!;
          painter.drawLine(
            prev.x,
            CANVAS_HEIGHT - prev.y,
            curr.x,
            CANVAS_HEIGHT - curr.y
          );
        }
      }
      painter.finishDrawing();
      await doc.save(pdfPath);

      const bitmap = await PdfRenderer.renderPageToBitmap({
        path: pdfPath,
        pageIndex: 0,
        scale: 2,
      });
      await PdfRenderer.writeBitmapToImage(bitmap, {
        outputPath: pngPath,
        format: 'png',
      });

      const base64 = await pngFile.base64();
      handleClear();
      onDone(base64);
    } finally {
      setIsCapturing(false);
    }
  };

  return (
    <Modal visible={visible} animationType="slide" transparent>
      <View
        className="flex-1 justify-center bg-black/50"
        style={{ padding: CANVAS_PADDING }}
      >
        <View className="gap-3 rounded-2xl bg-white p-4">
          <Text className="text-lg font-semibold text-zinc-900">
            Draw signature
          </Text>
          <View
            {...panResponder.panHandlers}
            className="overflow-hidden rounded-xl border border-zinc-200 bg-zinc-50"
            style={{ width: canvasWidth, height: CANVAS_HEIGHT }}
          >
            <Svg width={canvasWidth} height={CANVAS_HEIGHT}>
              {strokes.map((stroke, idx) => (
                <Path
                  key={idx}
                  d={strokeToSvgPath(stroke)}
                  stroke="#142452"
                  strokeWidth={3}
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  fill="none"
                />
              ))}
            </Svg>
          </View>
          <View className="flex-row justify-end gap-2">
            <Button variant="ghost" onPress={handleClear} isDisabled={isEmpty}>
              Clear
            </Button>
            <Button variant="secondary" onPress={handleCancel}>
              Cancel
            </Button>
            <Button
              variant="primary"
              onPress={handleDone}
              isDisabled={isEmpty || isCapturing}
            >
              {isCapturing ? 'Saving…' : 'Use signature'}
            </Button>
          </View>
        </View>
      </View>
    </Modal>
  );
}
