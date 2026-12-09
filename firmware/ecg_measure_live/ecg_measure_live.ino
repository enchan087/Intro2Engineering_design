#include <Arduino.h>

#if !defined(__AVR_ATmega328P__) || F_CPU != 16000000UL
#error "Select Arduino Uno (ATmega328P, 16 MHz)."
#endif

const uint16_t Fs = 250;
const uint8_t bufferSize = 64;
volatile uint16_t samples[bufferSize];
volatile uint8_t head = 0, tail = 0;

// AD8232 lead-off 출력: 전극이 떨어지면 HIGH (L14-2 배선: LO+ -> D10, LO- -> D11)
const uint8_t LO_PLUS = 10, LO_MINUS = 11;
const uint16_t LEAD_OFF = 0xFFFF;  // ADC(0~1023)에 없는 값으로 탈리 표시

ISR(TIMER1_COMPA_vect) {
  uint16_t sample = (digitalRead(LO_PLUS) || digitalRead(LO_MINUS)) ? LEAD_OFF : analogRead(A0);
  uint8_t next = (head + 1) % bufferSize;
  if (next != tail) {
    samples[head] = sample;
    head = next;
  }
}

void setup() {
  Serial.begin(19200);
  pinMode(LO_PLUS, INPUT);
  pinMode(LO_MINUS, INPUT);
  analogRead(A0);
  noInterrupts();
  TCCR1A = 0;
  TCCR1B = 0;
  TCNT1 = 0;
  OCR1A = F_CPU / 64UL / Fs - 1;
  TIFR1 = _BV(OCF1A);
  TIMSK1 = _BV(OCIE1A);
  TCCR1B = _BV(WGM12) | _BV(CS11) | _BV(CS10);
  interrupts();
}

void loop() {
  if (head == tail) return;
  uint16_t sample = samples[tail];
  tail = (tail + 1) % bufferSize;
  static uint8_t samplesInLine = 0;
  if (sample == LEAD_OFF) {
    Serial.print(F("nan"));  // MATLAB str2double -> NaN
  } else {
    Serial.print(sample * (5.0 / 1023), 3);
  }
  ++samplesInLine;
  if (samplesInLine == 25) {
    Serial.write('\n');
    samplesInLine = 0;
  } else {
    Serial.write(',');
  }
}
