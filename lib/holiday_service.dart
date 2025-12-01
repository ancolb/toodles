import 'package:http/http.dart' as http;
import 'dart:convert';

/// Abstract class to act as the target interface for the adapter,
/// defining the required properties and methods for any
/// subsequent adapter classes (in this case only getHolidayName)
abstract class HolidayService {
  Future<String?> getHolidayName({required DateTime date, String countryCode});
}

/// Expands on HolidayService to use the nager.date web API to
/// check if a given date is a holiday. Although this is the
/// only adapter being used in the project this structure allows
/// for future expansion using other means of checking a holiday.
class NagerDateHolidayAdapter implements HolidayService {
  @override
  Future<String?> getHolidayName({
    required DateTime date,
    String countryCode =
        "CA", //Defaults to a Canada country code, but could optionally be extended
  }) async {
    String? holiday;

    //Retrieve the http response from the web api
    final response = await http.get(
      Uri.parse(
        "https://date.nager.at/api/v3/publicholidays/${date.year}/$countryCode",
      ),
    );

    //Ensure a valid response was received
    if (response.statusCode == 200) {
      //Convert the received holiday json data to an object
      final List<dynamic> json = jsonDecode(response.body);

      // Iterate through each holiday in the json response, checking if
      // the date of the holiday matches the given date
      for (final row in json) {
        if (DateTime.parse(row["date"]) == date) {
          holiday = row["name"];
          break;
        }
      }
    }

    return holiday;
  }
}
