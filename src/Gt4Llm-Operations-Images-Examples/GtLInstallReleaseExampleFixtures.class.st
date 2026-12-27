"
I provide the setting of the examples of this package: an example launcher that installs and runs GT images on a fake host, with the actions this package ships.

My main methods:
- {{gtMethod:GtLInstallReleaseExampleFixtures>>#environmentOn:vmSession:}}: an operation environment on a fake host ({{gtClass:GtLFakeHost}}) of a given system, whose fake processes play the unpack, clone and download commands of its files service on its memory files; it serves a fake release archive ({{gtMethod:GtLInstallReleaseExampleFixtures>>#archiveContents}}) and registers the launcher's planner ({{gtClass:GtLExampleLauncherPlanner}})
- {{gtMethod:GtLInstallReleaseExampleFixtures>>#installation:in:facts:}}: an installation, a target that holds the image of `<images>/<name>` ({{gtClass:GtLImageTarget}} with a {{gtClass:GtLExampleLauncherEndpoint}}), with its journal; the facts of the release come from {{gtMethod:GtLInstallReleaseExampleFixtures>>#factSourceIn:}}
- {{gtMethod:GtLInstallReleaseExampleFixtures>>#installPlanOn:}} and {{gtMethod:GtLInstallReleaseExampleFixtures>>#installedImage}}: the Install image plan of an installation, and an installation once it ran
- {{gtMethod:GtLInstallReleaseExampleFixtures>>#interruptedInstallReadBackAfterARestart}}: an install killed while it unpacked, as the next VM session reads it back; {{gtMethod:GtLInstallReleaseExampleFixtures>>#holdTheDownloadLockOn:as:}}: the download lock held by another runner of this image

I build on {{gtClass:GtLOperationExampleFixtures}} (environments, a second image on the same disk, waits). I have no examples of my own; my subclasses are {{gtClass:GtLInstallReleaseExamples}}, {{gtClass:GtLInstallReleaseRepairExamples}} and {{gtClass:GtLLauncherExamples}}.
"
Class {
	#name : 'GtLInstallReleaseExampleFixtures',
	#superclass : 'GtLOperationExampleFixtures',
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> archiveContents [
	"A fake release archive: the files the fake host's unpack writes."

	^ '{"files":{"GlamorousToolkit.changes":"changes","GlamorousToolkit.image":"image"}}'
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> archiveSha [
	^ (SHA256 hashMessage: self archiveContents asByteArray) hex
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> cacheTheReleaseOn: aHost [
	"The release is in the download cache already, verified: an install skips its download."

	| aFile |
	aFile := aHost fileAt: (GtLLocation root: 'downloads' path: 'v1.1.84.zip').
	aFile parent ensureCreateDirectory.
	aFile writeStreamDo: [ :aStream | aStream nextPutAll: self archiveContents ]
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> environmentOn: aSystemHost processes: aProcessService vmSession: aString [
	"An environment on the fake host of aSystemHost's system with aProcessService as its processes; it serves the release, and the example launcher plans its installs."

	| aHost anEnvironment |
	aHost := GtLFakeHost on: aSystemHost processes: aProcessService.
	aHost serve: self archiveContents at: self releaseUrl.
	anEnvironment := self exampleEnvironmentOn: aHost vmSession: aString.
	anEnvironment noteLeaseHolder: aString.
	anEnvironment register: GtLExampleLauncherPlanner new.
	^ anEnvironment
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> environmentOn: aSystemHost vmSession: aString [
	"An environment on the fake host of aSystemHost's system, whose processes play the unpack, clone and download commands of its files service on its memory files."

	^ self
		environmentOn: aSystemHost
		processes: (GtLFakeProcesses new
				playFileCommands;
				yourself)
		vmSession: aString
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> factSourceIn: anEnvironment [
	^ GtLBlockFactSource new
		at: 'release v1.1.84'
			put: [ Dictionary new
					at: 'url' put: self releaseUrl;
					at: 'sha256' put: self archiveSha;
					yourself ];
		at: 'neededBytes' put: [ 1024 * 1024 * 1024 ];
		yourself
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> holdTheDownloadLockOn: anEnvironment as: aToken [
	"The lock of the release's download, held by aToken of a single flight of this VM session (another runner of this image); its holder is live while GtLSingleFlight class>>#running:during: runs for aToken."

	| aLock |
	aLock := GtLOwnedLock
			on: (anEnvironment host
					fileAt: (GtLLocation root: 'downloads' path: 'v1.1.84.zip.lock')).
	aLock file parent ensureCreateDirectory.
	self
		assert: (aLock
				createWith: (OrderedDictionary new
						at: 'vmSessionId' put: GtLSingleFlight currentVmSessionId;
						at: 'token' put: aToken;
						yourself)).
	^ aLock
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> installPlanOn: aTarget [
	^ GtLExampleLauncherPlanner new
		planFor: (self installRequest: (aTarget id allButFirst: 'installation:' size))
		on: aTarget
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> installRequest: aName [
	^ Dictionary new
		at: 'name' put: aName;
		at: 'release' put: 'v1.1.84';
		yourself
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> installation: aName in: anEnvironment facts: aFactSource [
	"A launcher's installation: a target that holds the image of <images>/aName, whose journal is <journals>/aName.jsonl."

	| aTarget |
	aTarget := GtLImageTarget
			id: 'installation:' , aName
			environment: anEnvironment
			journal: (GtLJournal
					file: (anEnvironment host
							fileAt: (GtLLocation root: 'journals' path: aName , '.jsonl')))
			factSource: aFactSource.
	aTarget
		imageEndpoint: (GtLExampleLauncherEndpoint folder: (GtLLocation root: 'images' path: aName) environment: anEnvironment).
	aTarget
		resources: {anEnvironment host canonicalKeyOf: (GtLLocation root: 'images' path: aName)}.
	^ aTarget
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> installedImage [
	"gt-1 installed by the example launcher: the target, after its Install release ended done."

	| anEnvironment aTarget |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	self
		assert: (anEnvironment runner submit: (self installPlanOn: aTarget)) isDone.
	^ aTarget
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> interruptedInstallReadBackAfterARestart [
	"The image was killed while it unpacked the cached release: its last lines say so. Answers the operation read back by the next VM session, and that session's target."

	| aFirst aTarget aGate anOperation aSecond aRestarted |
	aFirst := self environment
			beForking;
			yourself.
	aGate := Semaphore new.
	aFirst host unpackGate: aGate.
	self cacheTheReleaseOn: aFirst host.
	aTarget := self installation: 'gt-1' in: aFirst.
	anOperation := aFirst runner submit: (self installPlanOn: aTarget).
	self
		waitUntil: [ (anOperation environment host
				fileAt: (GtLLocation root: 'images' path: 'gt-1/GlamorousToolkit.changes'))
				exists ].
	aTarget journal writePolicy: [ 'this image is gone' ].
	anOperation terminate.
	self waitUntil: [ anOperation isEnded ].
	aFirst host unpackGate: nil.
	aSecond := self exampleEnvironmentOn: aFirst host vmSession: 'vm2'.
	aSecond noteLeaseHolder: 'vm2'.
	aSecond register: GtLExampleLauncherPlanner new.
	aRestarted := self installation: 'gt-1' in: aSecond.
	^ (aRestarted journal operationAt: anOperation id) -> aRestarted
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> releaseUrl [
	^ 'https://example.org/gt-v1.1.84.zip'
]

{ #category : 'fixtures' }
GtLInstallReleaseExampleFixtures >> secondImageOn: anEnvironment [
	"vm2 on the same disk, with the planners of the examples."

	^ (super secondImageOn: anEnvironment)
		register: GtLExampleLauncherPlanner new;
		yourself
]
