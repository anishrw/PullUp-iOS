//  Project: Pull Up
//  Author: Jay Bhalala
//  Course: CS371L

import Foundation
import CoreLocation

// how long a report counts as fresh before we treat the court as having no recent report (3 hours)
let reportExpirySeconds = 10800.0
// 90 days to delete inactive courts from the database
let inactivityLimitSeconds = 90.0 * 24 * 60 * 60

// court class that holds all the info for a single court plus its firestore document id
class Court {
    var name: String
    var address: String
    var hours: String
    var hoops: Int
    var latitude: Double
    var longitude: Double
    var status: String
    var lastReport: Date?
    var documentID: String
    // set up a court object with all of its property values
    init(name: String, address: String, hours: String, hoops: Int, latitude: Double, longitude: Double, status: String, lastReport: Date?, documentID: String) {
        self.name = name
        self.address = address
        self.hours = hours
        self.hoops = hoops
        self.latitude = latitude
        self.longitude = longitude
        self.status = status
        self.lastReport = lastReport
        self.documentID = documentID
    }
}

// get the current status of a court, but if the last report is older than 3 hours it doesn't count anymore so we just say no recent report
func getCourtStatus(court: Court) -> String {
    if court.lastReport != nil && Date().timeIntervalSince(court.lastReport!) < reportExpirySeconds {
        return court.status
    } else {
        return "No Recent Report"
    }
}

// give each status a number so we can sort courts from least busy to most busy (open is best, full is worst)
func getStatusRank(court: Court) -> Int {
    let status = getCourtStatus(court: court)
    if status == "Open" {
        return 0
    } else if status == "Some Space" {
        return 1
    } else if status == "Full" {
        return 2
    } else {
        return 3
    }
}

// figure out how far the user is from a court in miles, or show a placeholder if we don't know their location yet
func getCourtDistance(court: Court, userLocation: CLLocation?) -> String {
    if userLocation == nil {
        return "-- mi"
    }
    let courtLocation = CLLocation(latitude: court.latitude, longitude: court.longitude)
    let miles = userLocation!.distance(from: courtLocation) / 1609.34
    return String(format: "%.1f mi", miles)
}

// figure out how long ago the last report was made and turn it into a readable string like "5 min ago"
func getCourtReportTime(court: Court) -> String {
    if court.lastReport == nil {
        return "no reports yet"
    }
    let minutes = Int(Date().timeIntervalSince(court.lastReport!) / 60)
    if minutes < 1 {
        return "just now"
    } else if minutes < 60 {
        return "\(minutes) min ago"
    } else {
        return "\(minutes / 60) hr ago"
    }
}

// build the one line of info shown under each court with its distance, status, and how recent the last report is
func getCourtInfoLine(court: Court, userLocation: CLLocation?) -> String {
    let distance = getCourtDistance(court: court, userLocation: userLocation)
    let status = getCourtStatus(court: court)
    if status == "No Recent Report" {
        return "\(distance) • No Recent Report"
    }
    return "\(distance) • \(status) • \(getCourtReportTime(court: court))"
}
