import 'dart:io';

void main() {
  print("Welcome to Dart Programming Language");

  sayHello();

  var result = stdin.readLineSync();
  print("You entered: $result");

  int sum = add(10, 20);
  print("The sum of 10 and 20 is $sum");

  int subResult = sub(20, 5);
  print("The difference between 20 and 5 is $subResult");

  stdout.write("ENter a number : ");
  int number = int.parse(stdin.readLineSync()!);

  bool isEvenResult = isEven(number);
  print("The number $number is even: $isEvenResult");
}

void sayHello() {
  print("Hello, how are you?");
}

// shorthand syntax for functions
int add(int a, int b) => a + b;

int sub(int a, int b) {
  return a - b;
}

bool isEven(int number) {
  return number % 2 == 0 ? true : false;
}
