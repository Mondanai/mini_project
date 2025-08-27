import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

const String _baseUrl = 'http://localhost:3000';

class Expense {
  final int id;
  final int userId;
  final String item;
  final int paid;
  final DateTime date;

  Expense({
    required this.id,
    required this.userId,
    required this.item,
    required this.paid,
    required this.date,
  });

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'],
      userId: json['user_id'],
      item: json['item'],
      paid: json['paid'],
      date: DateTime.parse(json['date']),
    );
  }
}

Future<Map<String, dynamic>?> login() async {
  stdout.write('Username: ');
  String? username = stdin.readLineSync();
  stdout.write('Password: ');
  String? password = stdin.readLineSync();

  if (username == null || password == null) {
    return null;
  }

  try {
    final response = await http.post(
      Uri.parse('$_baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username ': username, 'password ': password}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      print('Invalid username or password');
      return null;
    }
  } catch (e) {
    print('Failed to connect to the server. Error: $e');
    return null;
  }
}

Future<List<Expense>> fetchAllExpenses(int userId) async {
  try {
    final response = await http.get(Uri.parse('$_baseUrl/expenses/all/$userId'));
    if (response.statusCode == 200) {
      List jsonResponse = jsonDecode(response.body);
      return jsonResponse.map((data) => Expense.fromJson(data)).toList();
    } else {
      print('Failed to load expenses.');
      return [];
    }
  } catch (e) {
    print('Failed to connect to the server. Error: $e');
    return [];
  }
}

Future<List<Expense>> fetchTodayExpenses(int userId) async {
  try {
    final response = await http.get(Uri.parse('$_baseUrl/expenses/today/$userId'));
    if (response.statusCode == 200) {
      List jsonResponse = jsonDecode(response.body);
      return jsonResponse.map((data) => Expense.fromJson(data)).toList();
    } else {
      print('Failed to load today\'s expenses.');
      return [];
    }
  } catch (e) {
    print('Failed to connect to the server. Error: $e');
    return [];
  }
}

Future<List<Expense>> searchExpenses(int userId, String item) async {
  try {
    final response = await http.get(Uri.parse('$_baseUrl/expenses/search/$userId?item=$item'));
    if (response.statusCode == 200) {
      List jsonResponse = jsonDecode(response.body);
      return jsonResponse.map((data) => Expense.fromJson(data)).toList();
    } else {
      print('Failed to search expenses.');
      return [];
    }
  } catch (e) {
    print('Failed to connect to the server. Error: $e');
    return [];
  }
}

Future<void> addExpense(int userId) async {
  stdout.write('Item: ');
  String? item = stdin.readLineSync();
  stdout.write('Paid: ');
  int? paid = int.tryParse(stdin.readLineSync() ?? '');

  if (item == null || paid == null) {
    print('Invalid input.');
    return;
  }

  try {
    final response = await http.post(
      Uri.parse('$_baseUrl/expenses/add'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'userId': userId, 'item': item, 'paid': paid}),
    );

    if (response.statusCode == 201) {
      print('Inserted!');
    } else {
      print('Failed to add expense.');
    }
  } catch (e) {
    print('Failed to connect to the server. Error: $e');
  }
}

Future<void> deleteExpense(int expenseId, int userId) async {
  try {
    final response = await http.delete(Uri.parse('$_baseUrl/expenses/delete/$expenseId/$userId'));
    if (response.statusCode == 200) {
      print('Deleted!');
    } else if (response.statusCode == 404) {
      print('Expense not found.');
    } else {
      print('Failed to delete expense.');
    }
  } catch (e) {
    print('Failed to connect to the server. Error: $e');
  }
}

void displayExpenses(List<Expense> expenses, {bool showTotal = true}) {
  print('---' * 10);
  if (expenses.isEmpty) {
    print('No expenses found.');
    return;
  }
  int total = 0;
  for (var expense in expenses) {
    final formattedDate = DateFormat('yyyy-MM-dd HH:mm:ss.SSS').format(expense.date);
    print('${expense.id}. ${expense.item} : ${expense.paid}\$ : $formattedDate');
    total += expense.paid;
  }
  if (showTotal) {
    print('Total expenses = ${total}\$');
  }
}

Future<void> showMenu(int userId, String username) async {
  bool running = true;
  while (running) {
    print('\n========== Expense Tracking App ==========');
    print('Welcome $username');
    print('1. All expenses');
    print('2. Today\'s expense');
    print('3. Search expense');
    print('4. Add new expense');
    print('5. Delete an expense');
    print('6. Exit');
    stdout.write('Choose...');
    String? choice = stdin.readLineSync();

    switch (choice) {
      case '1':
        print('---------- All expenses ----------');
        final allExpenses = await fetchAllExpenses(userId);
        displayExpenses(allExpenses);
        break;
      case '2':
        print('---------- Today\'s expenses ----------');
        final todayExpenses = await fetchTodayExpenses(userId);
        displayExpenses(todayExpenses);
        break;
      case '3':
        stdout.write('Item to search: ');
        String? item = stdin.readLineSync();
        if (item != null && item.isNotEmpty) {
          final searchResults = await searchExpenses(userId, item);
          if (searchResults.isEmpty) {
            print('No item: $item');
          } else {
            displayExpenses(searchResults, showTotal: false);
          }
        }
        break;
      case '4':
        print('===== Add new item =====');
        await addExpense(userId);
        break;
      case '5':
        print('===== Delete an item =====');
        stdout.write('Item id: ');
        int expenseId = int.tryParse(stdin.readLineSync() ?? '0') ?? 0;
        if (expenseId > 0) {
          await deleteExpense(expenseId, userId);
        }
        break;
      case '6':
        print('---------- Bye ----------');
        running = false;
        break;
      default:
        print('Invalid choice.');
    }
  }
}

void main() async {
  print('===== Login =====');
  final user = await login();
  if (user != null) {
    await showMenu(user['user_id'], user['username']);
  }
}
