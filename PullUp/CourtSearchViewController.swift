//  Project: Pull Up
//  Author: Jay Bhalala
//  Course: CS371L

import UIKit
import CoreLocation
import FirebaseCore
import FirebaseFirestore

class CourtSearchViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate, CLLocationManagerDelegate {

    @IBOutlet weak var searchBar: UISearchBar!
    @IBOutlet weak var tableView: UITableView!

    // cell id, segue id, the firestore db, the two court lists (all of them and the filtered search results), and location stuff to figure out distances
    let textCellIdentifier = "TextCell"
    let searchToDetailSegueIdentifier = "SearchToDetail"
    let db = Firestore.firestore()
    var allCourts = [Court]()
    var filteredCourts = [Court]()
    var locationManager: CLLocationManager = CLLocationManager()
    var userLocation: CLLocation?

    // set up the table view and search bar, ask the user for location permission, style the background, and load all the courts from the db
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Court Search"
        tableView.delegate = self
        tableView.dataSource = self
        tableView.backgroundColor = UIColor(named: "BackgroundColor")
        searchBar.delegate = self
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        reloadTable()
    }

    // clear the courts array and pull every court from the shared firestore courts collection, then run the current search filter on them
    func reloadTable() {
        allCourts = [Court]()
        db.collection("courts").getDocuments() { (querySnapshot, error) in
            if let error = error {
                print("Error getting documents: \(error)")
            } else {
                for document in querySnapshot!.documents {
                    if let name = document.data()["name"] as? String,
                       let address = document.data()["address"] as? String,
                       let hours = document.data()["hours"] as? String,
                       let hoops = document.data()["hoops"] as? Int,
                       let latitude = document.data()["latitude"] as? Double,
                       let longitude = document.data()["longitude"] as? Double {
                        let status = document.data()["status"] as? String ?? "No Recent Report"
                        var lastReport: Date? = nil
                        if let timestamp = document.data()["lastReport"] as? Timestamp {
                            lastReport = timestamp.dateValue()
                        }
                        self.allCourts.append(Court(name: name, address: address, hours: hours, hoops: hoops, latitude: latitude, longitude: longitude, status: status, lastReport: lastReport, documentID: document.documentID))
                    }
                }
                self.filterCourts()
            }
        }
    }

    // keep only the courts whose name contains what the user typed in the search bar (or all of them if the search is empty) and reload the table
    func filterCourts() {
        let searchText = (searchBar.text ?? "").lowercased()
        filteredCourts = [Court]()
        for court in allCourts {
            if searchText.isEmpty || court.name.lowercased().contains(searchText) {
                filteredCourts.append(court)
            }
        }
        tableView.reloadData()
    }

    // re-filter the list every time the user types or deletes a letter in the search bar
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        filterCourts()
    }

    // close the keyboard when the user hits the search key
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }

    // make sure the number of search results is accounted for in the table view's cell count
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredCourts.count
    }

    // set up each cell to show the court name on top and its distance, status, and last report time underneath
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: textCellIdentifier, for: indexPath)
        let court = filteredCourts[indexPath.row]
        var content = cell.defaultContentConfiguration()
        content.text = court.name
        content.secondaryText = getCourtInfoLine(court: court, userLocation: userLocation)
        cell.contentConfiguration = content
        cell.backgroundColor = UIColor(named: "BackgroundColor")
        cell.contentView.backgroundColor = UIColor(named: "BackgroundColor")
        return cell
    }

    // deselect the tapped row so it doesn't stay highlighted when the user comes back
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }

    // grab the newest location and refresh the distances if this is our first fix or the user has moved more than 25 meters
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let latestLocation: CLLocation = locations[locations.count - 1]
        if userLocation == nil || latestLocation.distance(from: userLocation!) > 25 {
            userLocation = latestLocation
            tableView.reloadData()
        }
    }

    // go back to the home screen without doing a search
    @IBAction func backButtonPressed(_ sender: Any) {
        dismiss(animated: true)
    }

    // pass the tapped court along to the court detail screen before the segue happens
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == searchToDetailSegueIdentifier,
           let destination = segue.destination as? CourtDetailViewController,
           let courtIndex = tableView.indexPathForSelectedRow?.row {
            destination.court = filteredCourts[courtIndex]
        }
    }
}
