import type { NativeStackNavigationProp } from '@react-navigation/native-stack';

import { PdfDocument } from '@doko/react-native-pdf-editor';
import { Ionicons } from '@expo/vector-icons';
import { useNavigation } from '@react-navigation/native';
import { Button, Card, Spinner, Typography, useToast } from 'heroui-native';
import { Pressable, ScrollView, View } from 'react-native';
import { FadeIn } from 'react-native-reanimated';

import type { RootStackParamList } from '@/app/_layout';

import { MasterLayout } from '@/components/MasterLayout';
import { useSourceDocument } from '@/utils/useSourceDocument';

function createSample() {
  const doc = PdfDocument.create();
  doc.createPage(612, 792);
  return doc;
}

type ExampleRoute = Exclude<keyof RootStackParamList, 'index'>;

type Example = {
  route: ExampleRoute;
  title: string;
  icon: keyof typeof Ionicons.glyphMap;
  badgeClassName: string;
  iconColor: string;
};

const EXAMPLES: Example[] = [
  {
    route: 'add-page',
    title: 'Add page',
    icon: 'document-attach-outline',
    badgeClassName: 'bg-blue-500/15',
    iconColor: '#3b82f6',
  },
  {
    route: 'add-text',
    title: 'Add text',
    icon: 'text-outline',
    badgeClassName: 'bg-violet-500/15',
    iconColor: '#8b5cf6',
  },
  {
    route: 'rotate',
    title: 'Rotate',
    icon: 'refresh-outline',
    badgeClassName: 'bg-amber-500/15',
    iconColor: '#f59e0b',
  },
  {
    route: 'sign',
    title: 'Sign',
    icon: 'create-outline',
    badgeClassName: 'bg-emerald-500/15',
    iconColor: '#10b981',
  },
  {
    route: 'sign-yubikey',
    title: 'Sign with YubiKey',
    icon: 'key-outline',
    badgeClassName: 'bg-teal-500/15',
    iconColor: '#14b8a6',
  },
  {
    route: 'verify-signature',
    title: 'Verify signature',
    icon: 'shield-checkmark-outline',
    badgeClassName: 'bg-cyan-500/15',
    iconColor: '#06b6d4',
  },
  {
    route: 'password',
    title: 'Password',
    icon: 'lock-closed-outline',
    badgeClassName: 'bg-rose-500/15',
    iconColor: '#f43f5e',
  },
  {
    route: 'diagnostics',
    title: 'Diagnostics',
    icon: 'pulse-outline',
    badgeClassName: 'bg-fuchsia-500/15',
    iconColor: '#d946ef',
  },
  {
    route: 'render-page',
    title: 'Render page',
    icon: 'image-outline',
    badgeClassName: 'bg-orange-500/15',
    iconColor: '#f97316',
  },
  {
    route: 'metadata',
    title: 'Metadata',
    icon: 'information-circle-outline',
    badgeClassName: 'bg-indigo-500/15',
    iconColor: '#6366f1',
  },
];

export default function Home() {
  const navigation =
    useNavigation<NativeStackNavigationProp<RootStackParamList>>();
  const { doc, sourceLabel, generateSample, pickFile, loading } =
    useSourceDocument();
  const { toast } = useToast();

  const handleGenerate = () => {
    generateSample(createSample);
    toast.show({ variant: 'success', label: 'Sample PDF generated' });
  };

  const handlePick = async () => {
    const picked = await pickFile();
    if (!picked) return;
    toast.show(
      picked.doc
        ? { variant: 'success', label: 'PDF loaded', description: picked.name }
        : {
            variant: 'danger',
            label: 'Could not open PDF',
            description: picked.error,
          }
    );
  };

  return (
    <MasterLayout>
      <ScrollView contentContainerClassName="gap-3 px-4 pb-6">
        <Typography.Heading className="text-center pt-6">
          PDF Editor
        </Typography.Heading>

        <Typography.Paragraph>
          You can generate a sample PDF or pick one from your device.
        </Typography.Paragraph>

        <Button variant="outline" onPress={handleGenerate}>
          Generate PDF
        </Button>

        <Button onPress={handlePick}>
          {loading ? (
            <Spinner entering={FadeIn.delay(50)} color="white" />
          ) : doc ? (
            'Pick another PDF'
          ) : (
            'Pick PDF'
          )}
        </Button>

        {doc && (
          <Typography.Paragraph color="muted">
            Source: {sourceLabel}
          </Typography.Paragraph>
        )}

        {doc && (
          <>
            <View className="flex-row flex-wrap gap-3">
              {EXAMPLES.map((example) => (
                <Pressable
                  key={example.route}
                  onPress={() => navigation.navigate(example.route)}
                  className="w-[47%] active:opacity-70"
                >
                  <Card variant="secondary">
                    <Card.Header>
                      <View
                        className={`h-11 w-11 items-center justify-center rounded-2xl ${example.badgeClassName}`}
                      >
                        <Ionicons
                          name={example.icon}
                          size={22}
                          color={example.iconColor}
                        />
                      </View>
                    </Card.Header>
                    <Card.Body className="mt-3">
                      <Card.Description>{example.title}</Card.Description>
                    </Card.Body>
                  </Card>
                </Pressable>
              ))}
            </View>
          </>
        )}
      </ScrollView>
    </MasterLayout>
  );
}
