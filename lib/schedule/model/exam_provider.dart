import 'dart:convert' show json;

import 'package:flutter/material.dart';
import 'package:we_pei_yang_flutter/auth/view/info/tju_rebind_dialog.dart';
import 'package:we_pei_yang_flutter/commons/network/classes_service.dart';
import 'package:we_pei_yang_flutter/commons/network/wpy_dio.dart';
import 'package:we_pei_yang_flutter/commons/preferences/common_prefs.dart';
import 'package:we_pei_yang_flutter/schedule/model/exam.dart';
import 'package:we_pei_yang_flutter/schedule/network/schdule_service.dart';

class ExamProvider with ChangeNotifier {
  String _owner = CommonPreferences.examOwner;
  List<Exam> _schoolExams = [];
  List<Exam> _customExams = [];

  set exams(List<Exam> newList) {
    _schoolExams = newList;
    _groupExams();
    notifyListeners();
  }

  bool get canEditCustomExams =>
      _owner.isNotEmpty && _owner == CommonPreferences.examOwner;

  bool isCustom(Exam exam) {
    return !_schoolExams.contains(exam) &&
        _customExams.any((item) => item.id == exam.id);
  }

  bool saveCustomExam(Exam exam) {
    if (!canEditCustomExams || _schoolExams.contains(exam)) return false;
    final index = _customExams.indexWhere((item) => item.id == exam.id);
    if (index == -1) {
      _customExams.add(exam);
    } else {
      _customExams[index] = exam;
    }
    _saveCustomExams();
    return true;
  }

  void deleteCustomExam(Exam exam) {
    if (!canEditCustomExams || !isCustom(exam)) return;
    _customExams.removeWhere((item) => item.id == exam.id);
    _saveCustomExams();
  }

  void _saveCustomExams() {
    CommonPreferences.customExamData(_owner).value =
        json.encode(ExamTable(_customExams));
    _groupExams();
    notifyListeners();
  }

  List<Exam> _finished = [];
  List<Exam> _unfinished = [];
  List<Exam> _upcoming = [];

  List<Exam> get finished => _finished;
  List<Exam> get unfinished => _unfinished;

  // 首页只展示已安排日期的未完成考试。
  List<Exam> get unscheduled => _upcoming;

  void _groupExams() {
    final today = DateUtils.dateOnly(DateTime.now());
    final pending = <Exam>[];
    _finished = [];
    _upcoming = [];
    for (final exam in [..._schoolExams, ..._customExams]) {
      final date = exam.scheduledDate;
      if (date == null) {
        pending.add(exam);
      } else if (date.isBefore(today)) {
        _finished.add(exam);
      } else {
        _upcoming.add(exam);
      }
    }
    _finished.sort((a, b) => b.date.compareTo(a.date));
    _upcoming.sort((a, b) => a.date.compareTo(b.date));
    _unfinished = [..._upcoming, ...pending];
  }

  /// notifier中也写一个hideExam，就可以在从设置页面pop至主页时，令主页的WpyExamWidget进行rebuild
  void set hideExam(bool value) {
    CommonPreferences.hideExam.value = value;
    notifyListeners();
  }

  bool get hideExam => CommonPreferences.hideExam.value;

  /// 使用后端爬虫（无需填写图形验证码）
  /// [CommonPreferences.useClassesBackend.value]决定了爬虫方式
  ///   --true: 使用后端的完整爬虫接口，直接获取办公网信息
  ///   --false: 仅使用后端ocr接口识别验证码
  /// 若失败则弹出TjuRebindDialog，用户手动填写图形验证码
  void refreshExamByBackend(BuildContext context) async {
    try {
      // 後端爬蟲沒了 天天出問題 暫時關閉 一方之後可能要用先這樣臨時處理
      // if (CommonPreferences.useClassesBackend.value && false) {
      //   var data = await ClassesBackendService.getClasses();
      //   if (data == null) throw WpyDioException(error: '云端获取课表失败');
      //   exams = data.item2;
      //   notifyListeners();
      await ClassesService.getClasses(context);
    } on DioException catch (_) {
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (BuildContext context) => TjuRebindDialog(),
      );
    }
  }

  /// 使用前端爬虫
  void refreshExam({
    void Function()? onSuccess,
    void Function(DioException)? onFailure,
  }) {
    ScheduleService.fetchExam(onResult: (exams) {
      this.exams = exams;
      try {
        CommonPreferences.examData.value = json.encode(ExamTable(exams));
      } catch (_) {}
      onSuccess?.call();
    }, onFailure: (e) {
      onFailure?.call(e);
    });
  }

  void readPref() {
    _owner = CommonPreferences.examOwner;
    _schoolExams = _readExams(CommonPreferences.examData);
    _customExams = _owner.isEmpty
        ? []
        : _readExams(CommonPreferences.customExamData(_owner));
    _groupExams();
  }

  List<Exam> _readExams(PrefsBean<String> data) {
    if (data.value.isEmpty) return [];
    try {
      return ExamTable.fromJson(json.decode(data.value)).exams;
    } catch (_) {
      data.clear();
      return [];
    }
  }

  /// 办公网解绑时清除数据
  void clear() {
    this.exams = [];
  }
}
