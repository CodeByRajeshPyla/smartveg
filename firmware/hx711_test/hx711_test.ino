// HX711 test: no Bluetooth, no LCD. Only checks that the load cell and HX711 work.
// Wiring: HX711 VCC -> 3V3, GND -> GND, DT -> D19, SCK -> D18
//         Load cell Red -> E+, Black -> E-, Green -> A+, White -> A-

#include "HX711.h"

HX711 scale;

void setup() {
  Serial.begin(115200);
  scale.begin(19, 18);   // DT = D19, SCK = D18
  Serial.println("HX711 test started");
}

void loop() {
  if (scale.wait_ready_timeout(1000)) {
    Serial.println(scale.read());   // raw value: should wobble, and change when pressed
  } else {
    Serial.println("HX711 not ready - check wires");
  }
  delay(300);
}
