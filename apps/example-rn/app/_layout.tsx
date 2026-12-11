import { NavigationContainer } from '@react-navigation/native';
import { createNativeStackNavigator } from '@react-navigation/native-stack';
import { HeroUINativeProvider } from 'heroui-native';
import { GestureHandlerRootView } from 'react-native-gesture-handler';
import { SafeAreaProvider } from 'react-native-safe-area-context';

import '../global.css';
import AddPageExample from './add-page';
import AddTextExample from './add-text';
import DiagnosticsExample from './diagnostics';
import Home from './index';
import MetadataExample from './metadata';
import PasswordExample from './password';
import RenderPageExample from './render-page';
import RotateExample from './rotate';
import SignExample from './sign';
import SignYubiKeyExample from './sign-yubikey';
import VerifySignatureExample from './verify-signature';

export type RootStackParamList = {
  'index': undefined;
  'add-page': undefined;
  'add-text': undefined;
  'rotate': undefined;
  'sign': undefined;
  'sign-yubikey': undefined;
  'verify-signature': undefined;
  'password': undefined;
  'render-page': undefined;
  'metadata': undefined;
  'diagnostics': undefined;
};

const Stack = createNativeStackNavigator<RootStackParamList>();

export default function RootLayout() {
  return (
    <GestureHandlerRootView style={{ flex: 1 }}>
      <HeroUINativeProvider>
        <SafeAreaProvider>
          <NavigationContainer>
            <Stack.Navigator initialRouteName="index">
              <Stack.Screen
                name="index"
                component={Home}
                options={{ title: 'PDF Editor', headerShown: false }}
              />
              <Stack.Screen
                name="add-page"
                component={AddPageExample}
                options={{ title: 'Add page' }}
              />
              <Stack.Screen
                name="add-text"
                component={AddTextExample}
                options={{ title: 'Add text' }}
              />
              <Stack.Screen
                name="rotate"
                component={RotateExample}
                options={{ title: 'Rotate' }}
              />
              <Stack.Screen
                name="sign"
                component={SignExample}
                options={{ title: 'Sign' }}
              />
              <Stack.Screen
                name="sign-yubikey"
                component={SignYubiKeyExample}
                options={{ title: 'Sign with YubiKey' }}
              />
              <Stack.Screen
                name="verify-signature"
                component={VerifySignatureExample}
                options={{ title: 'Verify signature' }}
              />
              <Stack.Screen
                name="password"
                component={PasswordExample}
                options={{ title: 'Password' }}
              />
              <Stack.Screen
                name="render-page"
                component={RenderPageExample}
                options={{ title: 'Render page' }}
              />
              <Stack.Screen
                name="metadata"
                component={MetadataExample}
                options={{ title: 'Metadata' }}
              />
              <Stack.Screen
                name="diagnostics"
                component={DiagnosticsExample}
                options={{ title: 'Diagnostics' }}
              />
            </Stack.Navigator>
          </NavigationContainer>
        </SafeAreaProvider>
      </HeroUINativeProvider>
    </GestureHandlerRootView>
  );
}
