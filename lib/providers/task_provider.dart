import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task.dart';

enum TaskFilter { all, active, completed }

class TaskProvider extends ChangeNotifier {
  List<Task> _tasks = [];
  TaskFilter _filter = TaskFilter.all;
  ThemeMode _themeMode = ThemeMode.system;
  String? _selectedCategory;
  
  static const String _tasksKey = 'tasks';
  static const String _themeKey = 'themeMode';

  List<Task> get tasks {
    List<Task> filteredTasks = _tasks;
    
    // Filter by completion status
    switch (_filter) {
      case TaskFilter.active:
        filteredTasks = filteredTasks.where((t) => !t.isCompleted).toList();
        break;
      case TaskFilter.completed:
        filteredTasks = filteredTasks.where((t) => t.isCompleted).toList();
        break;
      case TaskFilter.all:
        break;
    }
    
    // Filter by category if selected
    if (_selectedCategory != null) {
      filteredTasks = filteredTasks.where((t) => t.category == _selectedCategory).toList();
    }
    
    // Sort by priority (high first) then by creation date
    filteredTasks.sort((a, b) {
      int priorityCompare = b.priority.index.compareTo(a.priority.index);
      if (priorityCompare != 0) return priorityCompare;
      return b.createdAt.compareTo(a.createdAt);
    });
    
    return filteredTasks;
  }

  List<Task> get allTasks => _tasks;
  TaskFilter get filter => _filter;
  ThemeMode get themeMode => _themeMode;
  String? get selectedCategory => _selectedCategory;
  
  int get activeTasksCount => _tasks.where((t) => !t.isCompleted).length;
  int get completedTasksCount => _tasks.where((t) => t.isCompleted).length;
  
  List<String> get categories {
    final cats = _tasks.map((t) => t.category).whereType<String>().toSet().toList();
    cats.sort();
    return cats;
  }

  Future<void> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Load tasks
    final tasksJson = prefs.getString(_tasksKey);
    if (tasksJson != null) {
      final List<dynamic> decoded = json.decode(tasksJson);
      _tasks = decoded.map((item) => Task.fromJson(item)).toList();
    }
    
    // Load theme preference
    final themeIndex = prefs.getInt(_themeKey);
    if (themeIndex != null) {
      _themeMode = ThemeMode.values[themeIndex];
    }
    
    notifyListeners();
  }

  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final tasksJson = json.encode(_tasks.map((t) => t.toJson()).toList());
    await prefs.setString(_tasksKey, tasksJson);
  }

  Future<void> addTask(Task task) async {
    _tasks.add(task);
    await _saveTasks();
    notifyListeners();
  }

  Future<void> updateTask(Task task) async {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      _tasks[index] = task;
      await _saveTasks();
      notifyListeners();
    }
  }

  Future<void> deleteTask(String id) async {
    _tasks.removeWhere((t) => t.id == id);
    await _saveTasks();
    notifyListeners();
  }

  Future<void> toggleTaskCompletion(String id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index != -1) {
      _tasks[index].isCompleted = !_tasks[index].isCompleted;
      await _saveTasks();
      notifyListeners();
    }
  }

  void setFilter(TaskFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  void setCategory(String? category) {
    _selectedCategory = category;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.light) {
      _themeMode = ThemeMode.dark;
    } else {
      _themeMode = ThemeMode.light;
    }
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeKey, _themeMode.index);
    notifyListeners();
  }

  Future<void> clearCompleted() async {
    _tasks.removeWhere((t) => t.isCompleted);
    await _saveTasks();
    notifyListeners();
  }

  Task? getTaskById(String id) {
    try {
      return _tasks.firstWhere((t) => t.id == id);
    } catch (e) {
      return null;
    }
  }
}
