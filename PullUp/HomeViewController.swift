//  Project: Pull Up
//  Author: Jay Bhalala
//  Course: CS371L

import UIKit
import CoreLocation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

class HomeViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, CLLocationManagerDelegate {

    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var welcomeBackLabel: UILabel!

    // cell id, segue id, the firestore db, the courts array, and location stuff to figure out distances
    let textCellIdentifier = "TextCell"
    let homeToDetailSegueIdentifier = "HomeToDetail"
    let db = Firestore.firestore()
    var courts = [Court]()
    var locationManager: CLLocationManager = CLLocationManager()
    var userLocation: CLLocation?

    // set up the table view, ask the user for location permission, seed the starting courts if the db is empty, style the background, and kick off the welcome message
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Home"
        navigationItem.hidesBackButton = true
        tableView.delegate = self
        tableView.dataSource = self
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        createStartingCourtsIfNeeded()
        tableView.backgroundColor = UIColor(named: "BackgroundColor")

        welcomeBackLabel.alpha = 0
        showWelcomeMessage()
    }

    // reload the courts every time the screen comes back so the statuses and sort setting stay up to date
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadTable()
    }

    //Advay-Shows the welcome message once after the user logs in or creates an account.
    func showWelcomeMessage() {
        let shouldShowWelcomeMessage = UserDefaults.standard.bool(forKey: "shouldShowWelcomeMessage")

        if shouldShowWelcomeMessage == false {
            return
        }

        UserDefaults.standard.set(false, forKey: "shouldShowWelcomeMessage")

        if let userID = Auth.auth().currentUser?.uid {
            db.collection("users")
                .document(userID)
                .collection("settings")
                .document("preferences")
                .getDocument { document, error in

                    if let error = error {
                        print("Error loading display name: \(error)")
                        return
                    }

                    var displayName = ""

                    if let savedDisplayName = document?.data()?["displayName"] as? String {
                        displayName = savedDisplayName
                    }

                    if displayName.isEmpty {
                        self.welcomeBackLabel.text = "Welcome back!"
                    } else {
                        self.welcomeBackLabel.text = "Welcome back\n \(displayName)!"
                    }

                    self.welcomeBackLabel.alpha = 0

                    UIView.animate(withDuration: 1.0, delay: 0.3, options: [], animations: {
                        self.welcomeBackLabel.alpha = 1
                    }) { finished in
                        self.hideWelcomeMessage()
                    }
                }
        }
    }
    
    // Fades out the welcome message after five seconds.
    func hideWelcomeMessage() {
        UIView.animate(
            withDuration: 1.5,
            delay: 5.0,
            options: [],
            animations: {
                self.welcomeBackLabel.alpha = 0
            }
        )
    }

    // the very first time the app runs, if there are no courts in the db yet, add a few starting austin courts so the list isn't empty
    func createStartingCourtsIfNeeded() {
        db.collection("courts").getDocuments() { (querySnapshot, error) in
            if let error = error {
                print("Error getting documents: \(error)")
            } else if querySnapshot!.documents.count == 0 {
                self.addStartingCourt(name: "Gregory Gym", address: "2101 Speedway, Austin, TX", hours: "6 AM - 11 PM", hoops: 6, latitude: 30.2841, longitude: -97.7366, status: "Open", minutesAgo: 15)
                self.addStartingCourt(name: "Clark Field", address: "2001 San Jacinto Blvd, Austin, TX", hours: "7 AM - 10 PM", hoops: 4, latitude: 30.2832, longitude: -97.7325, status: "Some Space", minutesAgo: 45)
                self.addStartingCourt(name: "Pease Park Courts", address: "1100 Kingsbury St, Austin, TX", hours: "5 AM - 12 AM", hoops: 2, latitude: 30.2814, longitude: -97.7526, status: "Full", minutesAgo: 90)
                self.addStartingCourt(name: "Austin Recreation Center", address: "1301 Shoal Creek Blvd, Austin, TX", hours: "8 AM - 9 PM", hoops: 2, latitude: 30.2770, longitude: -97.7560, status: "Open", minutesAgo: 300)
                self.reloadTable()
            }
        }
    }

    // add one starting court to the firestore courts collection with all its fields and a fake recent report time, then handle any errors
    func addStartingCourt(name: String, address: String, hours: String, hoops: Int, latitude: Double, longitude: Double, status: String, minutesAgo: Int) {
        var ref: DocumentReference? = nil
        ref = db.collection("courts").addDocument(data: ["name": name, "address": address, "hours": hours, "hoops": hoops, "latitude": latitude, "longitude": longitude, "status": status, "lastReport": Date().addingTimeInterval(Double(-minutesAgo * 60))]) { error in
            if let error = error {
                print("Error adding document: \(error)")
            } else {
                print("Document added with ID: \(ref!.documentID)")
            }
        }
    }

    // clear the courts array and pull every court from firestore, delete any that haven't had a report in 3 months, then sort and show the rest
    func reloadTable() {
        courts = [Court]()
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
                        // use the last report time, or the created time if it was never reported, to see how long the court has gone with no activity
                        var lastActivity = lastReport
                        if lastActivity == nil, let createdTimestamp = document.data()["createdAt"] as? Timestamp {
                            lastActivity = createdTimestamp.dateValue()
                        }
                        // if the court has been inactive for over 3 months, delete it from the db and skip it
                        if lastActivity != nil && Date().timeIntervalSince(lastActivity!) > inactivityLimitSeconds {
                            self.db.collection("courts").document(document.documentID).delete()
                            continue
                        }
                        self.courts.append(Court(name: name, address: address, hours: hours, hoops: hoops, latitude: latitude, longitude: longitude, status: status, lastReport: lastReport, documentID: document.documentID))
                    }
                }
                self.sortCourts()
                self.tableView.reloadData()
            }
        }
    }

    // sort the courts either by nearest to the user or by least busy depending on what the user picked in settings
    func sortCourts() {
        let defaultSort = UserDefaults.standard.integer(forKey: "defaultSort")
        if defaultSort == 0 {
            if userLocation != nil {
                courts.sort(by: isCloserCourt)
            }
        } else {
            courts.sort(by: isLessBusyCourt)
        }
    }

    // compare two courts by how far each one is from the user so we can sort by nearest
    func isCloserCourt(courtA: Court, courtB: Court) -> Bool {
        let locationA = CLLocation(latitude: courtA.latitude, longitude: courtA.longitude)
        let locationB = CLLocation(latitude: courtB.latitude, longitude: courtB.longitude)
        return userLocation!.distance(from: locationA) < userLocation!.distance(from: locationB)
    }

    // compare two courts by how busy they are so we can sort from least busy to most busy
    func isLessBusyCourt(courtA: Court, courtB: Court) -> Bool {
        return getStatusRank(court: courtA) < getStatusRank(court: courtB)
    }

    // make sure the number of courts is accounted for in the table view's cell count
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return courts.count
    }

    // set up each cell to show the court name on top and its distance, status, and last report time underneath
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: textCellIdentifier, for: indexPath)
        let court = courts[indexPath.row]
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

    // grab the newest location and re-sort the list if this is our first fix or the user has moved more than 25 meters
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let latestLocation: CLLocation = locations[locations.count - 1]
        if userLocation == nil || latestLocation.distance(from: userLocation!) > 25 {
            userLocation = latestLocation
            sortCourts()
            tableView.reloadData()
        }
    }

    // pass the tapped court along to the court detail screen before the segue happens
    override func prepare(
        for segue: UIStoryboardSegue,
        sender: Any?
    ) {
        if segue.identifier == homeToDetailSegueIdentifier,
           let destination =
            segue.destination as? CourtDetailViewController,
           let courtIndex =
            tableView.indexPathForSelectedRow?.row {

            destination.court = courts[courtIndex]
        }
    }
}
