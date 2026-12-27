"
I am the planner of the example launcher's Install image: what a consumer writes for a kind of operation of its own.

For a request (a release and a name), I plan, from the facts of the release: the room check of the images root, a guard ({{gtClass:GtLCheckDiskSpaceAction}}), the download of the release with its sha256 ({{gtClass:GtLDownloadAction}}), the check that no image of the installation runs ({{gtClass:GtLImageCheckNoLiveImageAction}}), the unpack into `<images>/<name>` ({{gtClass:GtLUnpackAction}}) and the launcher's own record of the installation ({{gtClass:GtLExampleRecordInstallationAction}}). {{gtClass:GtLInstallReleaseExampleFixtures}} registers me in its environments, so every example of this package can plan with me.
"
Class {
	#name : 'GtLExampleLauncherPlanner',
	#superclass : 'GtLPlanner',
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'planning' }
GtLExampleLauncherPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	| aRelease anArchive aFolder |
	aRelease := aFacts at: 'release ' , (aRequest at: 'release').
	anArchive := GtLLocation
			root: 'downloads'
			path: (aRequest at: 'release') , '.zip'.
	aFolder := GtLLocation root: 'images' path: (aRequest at: 'name').
	(aPlan
		add: (GtLCheckDiskSpaceAction
				folder: (GtLLocation root: 'images' path: '')
				bytes: (aFacts at: 'neededBytes')
				purpose: 'an image')) role: #guard.
	aPlan
		add: (GtLDownloadAction
				url: (aRelease at: 'url')
				sha256: (aRelease at: 'sha256')
				file: anArchive).
	aPlan add: GtLImageCheckNoLiveImageAction new.
	aPlan add: (GtLUnpackAction archive: anArchive folder: aFolder).
	aPlan
		add: (GtLExampleRecordInstallationAction
				folder: aFolder
				release: (aRequest at: 'release'))
]

{ #category : 'accessing' }
GtLExampleLauncherPlanner >> kindKey [
	^ 'installImage'
]

{ #category : 'accessing' }
GtLExampleLauncherPlanner >> labelFor: aRequest [
	^ 'Install ' , (aRequest at: 'release') , ' as ' , (aRequest at: 'name')
]
