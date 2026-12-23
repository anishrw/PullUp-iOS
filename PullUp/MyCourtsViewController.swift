//  Project: Pull Up
//  Author: Advay Manjunath
//  Course: CS371L

import UIKit
import FirebaseAuth
import FirebaseFirestore

class MyCourtsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    @IBOutlet weak var myCourtsSegmentedControl: UISegmentedControl!
    @IBOutlet weak var courtTableView: UITableView!

    let db = Firestore.firestore()

    var savedCourts = [String]()
    var savedCourtDocumentIDs = [String]()
    var savedCourtDetails = [[String: Any]]()

    var myReports = [String]()
    var reportDocumentIDs = [String]()
    var myReportDetails = [[String: Any]]()

    var currentList = [String]()
    var currentDocumentIDs = [String]()

    // Sets up the table view and default segment. The list loads in viewWillAppear.
    override func viewDidLoad() {
        super.viewDidLoad()

        title = "My Courts"

        courtTableView.dataSource = self
        courtTableView.delegate = self
        courtTableView.backgroundColor = UIColor(named: "BackgroundColor")

        myCourtsSegmentedControl.selectedSegmentIndex = 0
    }

    // Reloads the selected list whenever the screen appears.
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        loadCurrentList()

        courtTableView.alpha = 0.0
        courtTableView.transform = CGAffineTransform(translationX: 0, y: 25)
    }

    // Fades and slides the table into its normal position.
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        UIView.animate(withDuration: 0.5, animations: {
            self.courtTableView.alpha = 1.0
            self.courtTableView.transform = .identity
        })
    }

    // Reloads the table when the user switches between courts and reports.
    @IBAction func segmentChanged(_ sender: UISegmentedControl) {
        loadCurrentList()
    }

    // Loads the correct Firestore list based on the selected segment.
    func loadCurrentList() {
        if myCourtsSegmentedControl.selectedSegmentIndex == 0 {
            loadSavedCourts()
        } else {
            loadMyReports()
        }
    }

    // Loads saved courts belonging to the currently signed in user.
    func loadSavedCourts() {
        guard let userID = Auth.auth().currentUser?.uid else {
            clearCourtTable()
            showLoginError()
            return
        }

        // read the shared courts first so each saved court shows its current status and details
        var liveCourtData = [String: [String: Any]]()
        db.collection("courts").getDocuments() { (querySnapshot, error) in
            if let error = error {
                print("Error getting documents: \(error)")
            } else {
                for document in querySnapshot!.documents {
                    liveCourtData[document.documentID] = document.data()
                }
                self.savedCourts = [String]()
                self.savedCourtDocumentIDs = [String]()
                self.savedCourtDetails = [[String: Any]]()
                self.db.collection("users").document(userID).collection("savedCourts").order(by: "createdAt", descending: true).getDocuments() { (querySnapshot, error) in
                    if let error = error {
                        print("Error getting documents: \(error)")
                    } else {
                        for document in querySnapshot!.documents {
                            let savedData = document.data()
                            let courtName = savedData["name"] as? String ?? "Unnamed Court"
                            var status = savedData["status"] as? String ?? "No Recent Report"
                            var detailData = savedData
                            if let live = liveCourtData[document.documentID] {
                                status = live["status"] as? String ?? status
                                detailData = live
                            }
                            self.savedCourts.append("\(courtName): \(status)")
                            self.savedCourtDocumentIDs.append(document.documentID)
                            self.savedCourtDetails.append(detailData)
                        }
                        self.showSavedCourts()
                    }
                }
            }
        }
    }

    // Loads reports submitted by the currently signed in user.
    func loadMyReports() {
        guard let userID = Auth.auth().currentUser?.uid else {
            clearCourtTable()
            showLoginError()
            return
        }

        db.collection("users")
            .document(userID)
            .collection("reports")
            .order(by: "createdAt", descending: true)
            .getDocuments { snapshot, error in

                if let error = error {
                    self.showDatabaseError(message: error.localizedDescription)
                    return
                }

                self.myReports.removeAll()
                self.reportDocumentIDs.removeAll()
                self.myReportDetails.removeAll()

                guard let documents = snapshot?.documents else {
                    self.showMyReports()
                    return
                }

                for document in documents {
                    let data = document.data()
                    let courtName = data["courtName"] as? String ?? "Unnamed Court"
                    let status = data["status"] as? String ?? "Report Submitted"

                    self.myReports.append("\(courtName): \(status)")
                    self.reportDocumentIDs.append(document.documentID)

                    // Saves the complete report so its details can be displayed later.
                    self.myReportDetails.append(data)
                }

                self.showMyReports()
            }
    }

    // Displays the user's saved courts in the table.
    func showSavedCourts() {
        currentList = savedCourts
        currentDocumentIDs = savedCourtDocumentIDs
        courtTableView.reloadData()
    }

    // Displays the user's submitted reports in the table.
    func showMyReports() {
        currentList = myReports
        currentDocumentIDs = reportDocumentIDs
        courtTableView.reloadData()
    }

    // Removes all current table data when no user is signed in.
    func clearCourtTable() {
        savedCourts.removeAll()
        savedCourtDocumentIDs.removeAll()
        savedCourtDetails.removeAll()

        myReports.removeAll()
        reportDocumentIDs.removeAll()
        myReportDetails.removeAll()

        currentList.removeAll()
        currentDocumentIDs.removeAll()

        courtTableView.reloadData()
    }

    // Deletes the selected saved court or report from the user's Firestore data.
    func deleteSelectedItem(at indexPath: IndexPath, completionHandler: @escaping (Bool) -> Void) {
        guard let userID = Auth.auth().currentUser?.uid else {
            showLoginError()
            completionHandler(false)
            return
        }

        guard indexPath.row < currentDocumentIDs.count else {
            completionHandler(false)
            return
        }

        let documentID = currentDocumentIDs[indexPath.row]
        var collectionName = "savedCourts"

        if myCourtsSegmentedControl.selectedSegmentIndex == 1 {
            collectionName = "reports"
        }

        db.collection("users")
            .document(userID)
            .collection(collectionName)
            .document(documentID)
            .delete { error in

                if let error = error {
                    self.showDatabaseError(message: error.localizedDescription)
                    completionHandler(false)
                    return
                }

                self.loadCurrentList()
                completionHandler(true)
            }
    }

    // Shows an alert when no Firebase user is signed in.
    func showLoginError() {
        let alert = UIAlertController(
            title: "Not Logged In",
            message: "Please log in before viewing My Courts.",
            preferredStyle: .alert
        )

        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // Shows an alert when a Firestore operation fails.
    func showDatabaseError(message: String) {
        let alert = UIAlertController(
            title: "Database Error",
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // Returns the number of rows needed for the selected list.
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return currentList.count
    }

    // Creates and configures each court or report table cell.
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)

        cell.textLabel?.text = currentList[indexPath.row]

        if myCourtsSegmentedControl.selectedSegmentIndex == 0 {
            cell.detailTextLabel?.text = "Tap to view court details"
            cell.accessoryType = .disclosureIndicator
        } else {
            cell.detailTextLabel?.text = "Tap to view submitted report"
            cell.accessoryType = .none
        }

        cell.backgroundColor = UIColor(named: "BackgroundColor")
        cell.contentView.backgroundColor = UIColor(named: "BackgroundColor")

        return cell
    }

    // Opens Court Detail or displays the selected submitted report.
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        if myCourtsSegmentedControl.selectedSegmentIndex == 0 {
            guard indexPath.row < savedCourtDetails.count else {
                return
            }

            let data = savedCourtDetails[indexPath.row]
            let name = data["name"] as? String ?? "Unnamed Court"
            let address = data["address"] as? String ?? ""
            let hours = data["hours"] as? String ?? ""
            let hoops = data["hoops"] as? Int ?? 0
            let latitude = data["latitude"] as? Double ?? 0
            let longitude = data["longitude"] as? Double ?? 0
            let status = data["status"] as? String ?? "No Recent Report"

            var lastReport: Date?

            if let timestamp = data["lastReport"] as? Timestamp {
                lastReport = timestamp.dateValue()
            }

            let court = Court(
                name: name,
                address: address,
                hours: hours,
                hoops: hoops,
                latitude: latitude,
                longitude: longitude,
                status: status,
                lastReport: lastReport,
                documentID: savedCourtDocumentIDs[indexPath.row]
            )

            performSegue(withIdentifier: "showCourtDetail", sender: court)
        } else {
            showSubmittedReport(at: indexPath)
        }
    }

    // Passes the selected court to the Court Detail screen.
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showCourtDetail",
           let destination = segue.destination as? CourtDetailViewController,
           let court = sender as? Court {

            destination.court = court
        }
    }

    // Creates the swipe to delete action for courts and reports.
    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {

        let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { _, _, completionHandler in
            self.deleteSelectedItem(at: indexPath, completionHandler: completionHandler)
        }

        let configuration = UISwipeActionsConfiguration(actions: [deleteAction])
        configuration.performsFirstActionWithFullSwipe = true

        return configuration
    }

    // Displays the status, number of open hoops, and submission time of a report.
    func showSubmittedReport(at indexPath: IndexPath) {
        guard indexPath.row < myReportDetails.count else {
            return
        }

        let report = myReportDetails[indexPath.row]
        let courtName = report["courtName"] as? String ?? "Unnamed Court"
        let status = report["status"] as? String ?? "Unknown Status"
        let openHoops = report["openHoops"] as? Int ?? 0

        var submittedTime = "Time unavailable"

        if let timestamp = report["createdAt"] as? Timestamp {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            submittedTime = formatter.string(from: timestamp.dateValue())
        }

        let message = "Status: \(status)\n" +
            "Open hoops: \(openHoops)\n" +
            "Submitted: \(submittedTime)"

        let alert = UIAlertController(
            title: courtName,
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
