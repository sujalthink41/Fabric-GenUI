import 'dart:io';

class Person {
  String name;

  Person({required this.name});

  void sayHello() {
    print("Hello, my name is $name");
  }
}

// late allows us to declare a varible that will be initialized later and it not be null
late String name2;

// basic input and output operations using stdin and stdout
void main() {
  print("Welcome to Dart Programming Language");

  // stdout.write("Enter your name: ");
  // var name = stdin.readLineSync();
  // print("Hello $name");

  // print("Learning input and output operations");

  // stdout.write("Enter your age: ");
  // var age = stdin.readLineSync();
  // print("Your age is $age");

  // stdout.write("Enter your email address: ");
  // var email = stdin.readLineSync();
  // print("Your email address is $email");

  // in the latest version of Dart, we dont need to specify the new keyword to create an object
  // var person = new Person(name: "John");
  var person = Person(name: "John");
  person.sayHello();

  // non-nullable types
  String name = "kinso";
  print(name);

  name = "Bell";
  print(name);

  // nullable types
  String? nam1;
  print(nam1);

  int? num;
  print(num);

  if (num != null)
    print("num is not null");
  else
    print("num is 100percent null");

  bool isStudent = true;
  print(isStudent);

  name2 = "Lily";
  print(name2);
}
