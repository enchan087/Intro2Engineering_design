#include <Arduino.h>

#if !defined(__AVR_ATmega328P__) || F_CPU != 16000000UL
#error "Select Arduino Uno (ATmega328P, 16 MHz)."
#endif

const uint16_t Fs = 250;
const uint8_t bufferSize = 64;
volatile uint16_t samples[bufferSize];
volatile uint8_t head = 0, tail = 0;

ISR(TIMER1_COMPA_vect) {
  uint16_t sample = analogRead(A0);
  uint8_t next = (head + 1) % bufferSize;
  if (next != tail) {
    samples[head] = sample;
    head = next;
  }
}

void setup() {
  Serial.begin(19200);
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
  Serial.print(sample * (5.0 / 1023), 3);
  ++samplesInLine;
  if (samplesInLine == 25) {
    Serial.write('\n');
    samplesInLine = 0;
  } else {
    Serial.write(',');
  }
}
