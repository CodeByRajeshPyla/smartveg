// SmartVeg scale: load cell + HX711 + 16x2 I2C LCD + BLE
// Wiring: HX711 VCC->3V3, GND->GND, DT->D19, SCK->D18
//         Load cell Red->E+, Black->E-, Green->A+, White->A-
//         LCD VCC->VN (top, next to GND = 5V), GND->GND, SDA->D21, SCL->D22
// Serial Monitor 115200: t = tare, c250 = calibrate with 250 g on the pan

#include "HX711.h"
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLE2902.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>

#define DT_PIN  19
#define SCK_PIN 18
#define SDA_PIN 21
#define SCL_PIN 22
#define LCD_ADDRESS 0x27

LiquidCrystal_I2C lcd(LCD_ADDRESS, 16, 2);
#define CALIBRATION_FACTOR 99.46  // measured 2026-12-19 with c250 (250 g on the pan)

#define SERVICE_UUID        "12345678-1234-1234-1234-1234567890ab"
#define CHARACTERISTIC_UUID "abcd1234-5678-90ab-cdef-1234567890ab"

HX711 scale;
BLECharacteristic *weightChar;
bool phoneConnected = false;
volatile bool tareRequested = false;   // set by the phone, done in loop()

float last5[5] = {0, 0, 0, 0, 0};
int idx = 0;

class ServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer *s) { phoneConnected = true; Serial.println(">>> Phone connected"); }
  void onDisconnect(BLEServer *s) { phoneConnected = false; BLEDevice::startAdvertising(); }
};

class TareCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *c) {
    if (String(c->getValue().c_str()) == "t") tareRequested = true;
  }
};

// Stable = the last 5 readings are within 5 g of each other
bool isStable() {
  float hi = last5[0], lo = last5[0];
  for (int i = 1; i < 5; i++) {
    hi = max(hi, last5[i]);
    lo = min(lo, last5[i]);
  }
  return hi - lo < 5.0;
}

void doTare() {
  scale.tare(20);
  for (int i = 0; i < 5; i++) last5[i] = 0;
  Serial.println(">>> TARED");
}

// Line 2 of the LCD: "0.256 kg OK" or "0.256 kg .."
void showWeight(float grams, bool stable) {
  lcd.setCursor(0, 1);
  lcd.print(grams / 1000.0, 3);
  lcd.print(" kg ");
  lcd.print(stable ? "OK " : ".. ");
  lcd.print("    ");   // clear leftover characters from a longer number
}

void setup() {
  Serial.begin(115200);
  Serial.println(">>> SmartVeg firmware v4 (commands: t = tare, c250 = calibrate)");

  // LCD first, so the screen shows what is happening even if the HX711 has a problem
  Wire.begin(SDA_PIN, SCL_PIN);
  lcd.init();
  lcd.backlight();
  lcd.setCursor(0, 0);
  lcd.print("SmartVeg Scale");
  lcd.setCursor(0, 1);
  lcd.print("Starting...");

  scale.begin(DT_PIN, SCK_PIN);
  while (!scale.wait_ready_timeout(1000)) {
    Serial.println(">>> HX711 not found - check wires");
    lcd.setCursor(0, 1);
    lcd.print("HX711 error     ");
  }
  scale.set_scale(CALIBRATION_FACTOR);
  lcd.setCursor(0, 1);
  lcd.print("Keep pan empty  ");
  delay(3000);   // let the HX711 and load cell settle after power-on before zeroing
  doTare();

  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Weight:");

  BLEDevice::init("ESP32-Scale");
  BLEServer *server = BLEDevice::createServer();
  server->setCallbacks(new ServerCallbacks());
  BLEService *service = server->createService(SERVICE_UUID);
  weightChar = service->createCharacteristic(
    CHARACTERISTIC_UUID,
    BLECharacteristic::PROPERTY_READ |
    BLECharacteristic::PROPERTY_NOTIFY |
    BLECharacteristic::PROPERTY_WRITE);
  weightChar->addDescriptor(new BLE2902());
  weightChar->setCallbacks(new TareCallbacks());
  service->start();
  BLEDevice::getAdvertising()->addServiceUUID(SERVICE_UUID);
  BLEDevice::startAdvertising();
  Serial.println(">>> Scale + BLE ready");
}

void loop() {
  // Serial commands:  t = tare     c250 = calibrate with a 250 g weight on the pan
  if (Serial.available()) {
    String cmd = Serial.readStringUntil('\n');
    cmd.trim();
    if (cmd == "t") {
      tareRequested = true;
    } else if (cmd.startsWith("c")) {
      float known = cmd.substring(1).toFloat();
      if (known > 0) {
        float factor = scale.get_value(20) / known;   // raw counts per gram
        scale.set_scale(factor);
        for (int i = 0; i < 5; i++) last5[i] = known;
        Serial.print(">>> New factor: ");
        Serial.println(factor, 2);
        Serial.println(">>> Write this number into CALIBRATION_FACTOR");
      }
    }
  }
  if (tareRequested) {
    tareRequested = false;
    doTare();
  }

  if (!scale.wait_ready_timeout(500)) {
    Serial.println(">>> HX711 not ready - loose wire?");
    return;
  }

  float grams = scale.get_units(5);
  if (abs(grams) < 2) grams = 0;   // empty pan shows 0, no flicker

  last5[idx] = grams;
  idx = (idx + 1) % 5;

  bool stable = isStable();
  showWeight(grams, stable);

  String payload = String(grams, 1) + "," + (stable ? "1" : "0");
  if (phoneConnected) {
    weightChar->setValue(payload.c_str());
    weightChar->notify();
  }
  Serial.println(payload);
  delay(200);
}
