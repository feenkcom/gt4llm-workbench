"
I am the outside world of a workbench as seams, injected per workbench so that examples run the workbench with fakes, without processes, images or network: the process runner, port probe, clock (stamps only), waiter (real time with timeouts), id generator, downloader, control channel connector, operation scheduler, Epicea log access, package exporter, the platform (GtLPlatform) and what the manager knows of its GT (GtLManagerGtBase). I also hold the agent home, the manager's inherited environment variables, its VM session id and its private and manager directories.
"
Class {
	#name : 'GtLWorkbenchEnvironment',
	#superclass : 'Object',
	#instVars : [
		'processRunner',
		'portProbe',
		'clock',
		'waiter',
		'idGenerator',
		'downloader',
		'channelConnector',
		'scheduler',
		'vmSessionId',
		'epicea',
		'packageExporter',
		'managerGtBase',
		'machineState',
		'givenState'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> agentHome [
	"The home of the account the image runs as, from the platform's account database: a copied, headless or CI manager image may run with another HOME. Only a platform without that database falls back to the image's home."

	^ self
		givenAt: #agentHome
		orRead: [ self platform accountHomePath
				ifNil: [ FileLocator home asFileReference ]
				ifNotNil: [ :aPath | aPath asFileReference ] ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> agentHome: aDirectory [
	self given: #agentHome put: aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> channelConnector [
	^ channelConnector ifNil: [ channelConnector := GtLChannelConnector new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> channelConnector: aConnector [
	channelConnector := aConnector
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> clock [
	^ clock ifNil: [ clock := GtLWorkbenchClock new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> clock: aClock [
	clock := aClock
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> downloader [
	^ downloader ifNil: [ downloader := GtLDownloader new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> downloader: aDownloader [
	downloader := aDownloader
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> epicea [
	^ epicea ifNil: [ epicea := GtLEpiceaLogAccess new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> epicea: anEpiceaLogAccess [
	epicea := anEpiceaLogAccess
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> fromThisMachine: aKey read: aBlock [
	"What aBlock reads of the machine and the VM session the image runs in, read once per image start: a copied image forgets what the saving one read (resetAfterImageStart) and reads it again where it runs."

	^ (machineState ifNil: [ machineState := Dictionary new ])
		at: aKey
		ifAbsentPut: aBlock
]

{ #category : 'private' }
GtLWorkbenchEnvironment >> given: aKey put: aValueOrNil [
	"An example's or a client's own value for aKey, kept apart from what is read of the machine; nil gives it back to the machine."

	aValueOrNil
		ifNil: [ givenState ifNotNil: [ :theValues | theValues removeKey: aKey ifAbsent: [ nil ] ] ]
		ifNotNil: [ (givenState ifNil: [ givenState := Dictionary new ]) at: aKey put: aValueOrNil ]
]

{ #category : 'private' }
GtLWorkbenchEnvironment >> givenAt: aKey orRead: aBlock [
	"The value given for aKey (given:put:), else what aBlock reads of this machine once per image start (fromThisMachine:read:)."

	givenState ifNotNil: [ :theValues | theValues at: aKey ifPresent: [ :aValue | ^ aValue ] ].
	^ self fromThisMachine: aKey read: aBlock
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> idGenerator [
	^ idGenerator ifNil: [ idGenerator := GtLIdGenerator new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> idGenerator: anIdGenerator [
	idGenerator := anIdGenerator
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> inheritedEnvironment [
	^ self
		givenAt: #inheritedEnvironment
		orRead: [ Smalltalk os environment asDictionary ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> inheritedEnvironment: aDictionary [
	self given: #inheritedEnvironment put: aDictionary
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> managerDirectory [
	"The installation of the manager image, whose release the work sessions are compared with."

	^ self
		givenAt: #managerDirectory
		orRead: [ FileLocator imageDirectory asFileReference ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> managerDirectory: aDirectory [
	self given: #managerDirectory put: aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> managerGtBase [
	^ managerGtBase ifNil: [ managerGtBase := GtLManagerGtBase current ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> managerGtBase: aManagerGtBase [
	managerGtBase := aManagerGtBase
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> now [
	^ self clock now
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> packageExporter [
	"Exports the packages a fresh session image loads (GtLPackageExporter); examples fake it where the export is not their subject."

	^ packageExporter ifNil: [ packageExporter := GtLPackageExporter new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> packageExporter: aPackageExporter [
	packageExporter := aPackageExporter
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> platform [
	"The operating system as the workbench uses it: process ids, the shell of its scripts and hooks, the default terminal, the names of GT's downloads (GtLPlatform). The one a client gives (platform:), else the platform class that runs on this system (GtLPlatform class>>forOSPlatform:)."

	^ self
		givenAt: #platform
		orRead: [ GtLPlatform forOSPlatform: OSPlatform current ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> platform: aPlatform [
	self given: #platform put: aPlatform
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> portProbe [
	^ portProbe ifNil: [ portProbe := GtLPortProbe new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> portProbe: aPortProbe [
	portProbe := aPortProbe
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> privateDirectory [
	"Files with secret values, outside every session folder."

	^ self
		givenAt: #privateDirectory
		orRead: [ FileLocator temp asFileReference / self platform privateDirectoryName ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> privateDirectory: aDirectory [
	self given: #privateDirectory put: aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> processRunner [
	^ processRunner ifNil: [ processRunner := GtLProcessRunner new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> processRunner: aProcessRunner [
	processRunner := aProcessRunner
]

{ #category : 'session management' }
GtLWorkbenchEnvironment >> resetAfterImageStart [
	"A snapshot keeps what the saving image read of its machine: its environment variables (HOME, PATH, ...), the account's home, the image's folder, the temp folder and the platform. This start reads them again; what an example or a client gave (given:put:) stays."

	machineState := nil
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> scheduler [
	^ scheduler ifNil: [ scheduler := GtLBackgroundScheduler new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> scheduler: aScheduler [
	scheduler := aScheduler
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> vmSessionId [
	"The VM session of this image: a copy of a manager image runs the same objects in another VM session."

	^ vmSessionId ifNil: [ Smalltalk session id asString ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> vmSessionId: aString [
	vmSessionId := aString
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> waiter [
	^ waiter ifNil: [ waiter := GtLWaiter new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> waiter: aWaiter [
	waiter := aWaiter
]
