"
I am the outside world of one workbench: what it reads of the machine and the services it acts through.

Each part is a seam, a place where an example or a client puts a fake in place of the real thing, so that examples run a workbench without processes, images or network.

My seams: the host ({{gtClass:GtLHost}}: the operating system as the workbench uses it), the port probe, the clock ({{gtClass:GtLWorkbenchClock}}), the poller ({{gtClass:GtLConditionPoller}}), the id generator ({{gtClass:GtLIdGenerator}}), the control channel connector ({{gtClass:GtLChannelConnector}}), the operation scheduler ({{gtClass:GtLOperationScheduler}}: {{gtClass:GtLForkingScheduler}} by default, at the workbench's background priority), the package exporter ({{gtClass:GtLPackageExporter}}: the packages a fresh agent image loads), what the workbench image knows of its GT ({{gtClass:GtLWorkbenchImageGtBase}}), the look-up of the latest GT release ({{gtClass:GtLLatestGtRelease}}) and, for examples, whether the image manages work sessions ({{gtMethod:GtLWorkbenchSystem>>#managesSessions:}}) and the form choice classes the request form offers besides the built-in ones ({{gtMethod:GtLWorkbenchSystem>>#exampleFormChoiceClasses:}}). I also answer the agent home (the home of the account the image runs as, not its HOME variable), the inherited environment variables, the VM session id, the private directory for files with secret values and the workbench image's installation folder.

What I read of the machine is read once per image start, and a copy of the image reads it again where it runs ({{gtMethod:GtLWorkbenchSystem>>#resetAfterImageStart}}); a value an example or a client gives ({{gtMethod:GtLWorkbenchSystem>>#given:put:}}) stays.
"
Class {
	#name : 'GtLWorkbenchSystem',
	#superclass : 'Object',
	#instVars : [
		'portProbe',
		'clock',
		'poller',
		'idGenerator',
		'channelConnector',
		'scheduler',
		'vmSessionId',
		'packageExporter',
		'workbenchImageGtBase',
		'latestGtRelease',
		'machineState',
		'givenState',
		'exampleFormChoiceClasses'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkbenchSystem >> agentHome [
	"The home of the account the image runs as, from the host's account database: a copied, headless or CI workbench image may run with another HOME. Only a host without that database falls back to the image's home."

	^ self
		givenAt: #agentHome
		orRead: [ self host account homePath
				ifNil: [ FileLocator home asFileReference ]
				ifNotNil: [ :aPath | aPath asFileReference ] ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> agentHome: aDirectory [
	self given: #agentHome put: aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> channelConnector [
	^ channelConnector ifNil: [ channelConnector := GtLChannelConnector new ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> channelConnector: aConnector [
	channelConnector := aConnector
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> clock [
	^ clock ifNil: [ clock := GtLWorkbenchClock new ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> clock: aClock [
	clock := aClock
]

{ #category : 'examples' }
GtLWorkbenchSystem >> exampleFormChoiceClasses [
	"The extension classes that exist only for the examples which this environment's workbenches offer; none for the real one."

	^ exampleFormChoiceClasses ifNil: [ #() ]
]

{ #category : 'examples' }
GtLWorkbenchSystem >> exampleFormChoiceClasses: aCollectionOfClasses [
	exampleFormChoiceClasses := aCollectionOfClasses
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> fromThisMachine: aKey read: aBlock [
	"What aBlock reads of the machine and the VM session the image runs in, read once per image start: a copied image forgets what the saving one read (resetAfterImageStart) and reads it again where it runs."

	^ (machineState ifNil: [ machineState := Dictionary new ])
		at: aKey
		ifAbsentPut: aBlock
]

{ #category : 'private' }
GtLWorkbenchSystem >> given: aKey put: aValueOrNil [
	"An example's or a client's own value for aKey, kept apart from what is read of the machine; nil gives it back to the machine."

	aValueOrNil
		ifNil: [ givenState ifNotNil: [ :theValues | theValues removeKey: aKey ifAbsent: [ nil ] ] ]
		ifNotNil: [ (givenState ifNil: [ givenState := Dictionary new ]) at: aKey put: aValueOrNil ]
]

{ #category : 'private' }
GtLWorkbenchSystem >> givenAt: aKey orRead: aBlock [
	"The value given for aKey (given:put:), else what aBlock reads of this machine once per image start (fromThisMachine:read:)."

	givenState ifNotNil: [ :theValues | theValues at: aKey ifPresent: [ :aValue | ^ aValue ] ].
	^ self fromThisMachine: aKey read: aBlock
]

{ #category : 'views' }
GtLWorkbenchSystem >> gtSeamsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Seams';
		priority: 5;
		question: 'Which object stands for each part of the outside world this workbench uses, and is it the real one or an example''s fake?';
		items: [ {'host' -> self host.
				'port probe' -> self portProbe.
				'clock' -> self clock.
				'poller' -> self poller.
				'id generator' -> self idGenerator.
				'channel connector' -> self channelConnector.
				'scheduler' -> self scheduler.
				'package exporter' -> self packageExporter.
				'GT of the workbench image' -> self workbenchImageGtBase.
				'latest GT release' -> self latestGtRelease.
				'agent home' -> self agentHome.
				'private directory' -> self privateDirectory.
				'VM session' -> self vmSessionId} ];
		column: 'Seam'
			text: [ :each | each key ]
			width: 180;
		column: 'Object' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> host [
	"The operating system as the workbench uses it (GtLHost): processes, files, the shell of its scripts and hooks, the default terminal, the layout and download names of GT, the account. The one a client gives (host:), else the host of this VM (GtLHost class>>current)."

	^ self givenAt: #host orRead: [ GtLHost current ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> host: aHost [
	self given: #host put: aHost
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> idGenerator [
	^ idGenerator ifNil: [ idGenerator := GtLIdGenerator new ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> idGenerator: anIdGenerator [
	idGenerator := anIdGenerator
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> inheritedEnvironment [
	^ self
		givenAt: #inheritedEnvironment
		orRead: [ Smalltalk os environment asDictionary ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> inheritedEnvironment: aDictionary [
	self given: #inheritedEnvironment put: aDictionary
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> latestGtRelease [
	"Looks up the latest GT release in the background (GtLLatestGtRelease); examples fake it with a fixed tag."

	^ latestGtRelease ifNil: [ latestGtRelease := GtLLatestGtRelease system: self ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> latestGtRelease: aLatestGtRelease [
	latestGtRelease := aLatestGtRelease
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> managesSessions: aBooleanOrNil [
	"Given by examples, which must run the same in an agent image; nil gives it back to the image."

	self given: #managesSessions put: aBooleanOrNil
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> managesSessionsOrRead: aBlock [
	"Whether the image manages work sessions: the value given (managesSessions:), else what aBlock reads. Unlike the rest of the machine it is read each time, so that a copy of the workbench image started as an agent image never keeps the answer of the workbench image."

	givenState
		ifNotNil: [ :theValues | theValues at: #managesSessions ifPresent: [ :aValue | ^ aValue ] ].
	^ aBlock value
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> now [
	^ self clock now
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> packageExporter [
	"Exports the packages a fresh agent image loads (GtLPackageExporter); examples fake it where the export is not their subject."

	^ packageExporter ifNil: [ packageExporter := GtLPackageExporter new ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> packageExporter: aPackageExporter [
	packageExporter := aPackageExporter
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> poller [
	^ poller ifNil: [ poller := GtLConditionPoller new ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> poller: aPoller [
	poller := aPoller
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> portProbe [
	^ portProbe ifNil: [ portProbe := self host ports ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> portProbe: aPortProbe [
	portProbe := aPortProbe
]

{ #category : 'printing' }
GtLWorkbenchSystem >> printOn: aStream [
	aStream nextPutAll: 'workbench system'.
	vmSessionId
		ifNotNil: [ aStream
				nextPutAll: ' of VM session ';
				nextPutAll: vmSessionId asString ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> privateDirectory [
	"Files with secret values, outside every session folder."

	^ self
		givenAt: #privateDirectory
		orRead: [ FileLocator temp asFileReference / self host account privateDirectoryName ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> privateDirectory: aDirectory [
	self given: #privateDirectory put: aDirectory
]

{ #category : 'session management' }
GtLWorkbenchSystem >> resetAfterImageStart [
	"A snapshot keeps what the saving image read of its machine: its environment variables (HOME, PATH, ...), the account's home, the image's folder, the temp folder and the host. This start reads them again; what an example or a client gave (given:put:) stays. A look-up of the latest GT release that ran in the saving image is forgotten, its last tag is not."

	machineState := nil.
	latestGtRelease ifNotNil: [ :aRelease | aRelease forgetRefresh ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> scheduler [
	"Where the workbench's operations and background work run: each in a process of its own (GtLForkingScheduler), unless an example gives its own."

	^ scheduler ifNil: [ scheduler := GtLForkingScheduler new ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> scheduler: aScheduler [
	scheduler := aScheduler
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> vmSessionId [
	"The VM session of this image: a copy of a workbench image runs the same objects in another VM session."

	^ vmSessionId ifNil: [ Smalltalk session id asString ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> vmSessionId: aString [
	vmSessionId := aString
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> workbenchImageDirectory [
	"The installation of the workbench image, whose release the work sessions are compared with."

	^ self
		givenAt: #workbenchImageDirectory
		orRead: [ FileLocator imageDirectory asFileReference ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> workbenchImageDirectory: aDirectory [
	self given: #workbenchImageDirectory put: aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> workbenchImageGtBase [
	^ workbenchImageGtBase ifNil: [ workbenchImageGtBase := GtLWorkbenchImageGtBase current ]
]

{ #category : 'accessing' }
GtLWorkbenchSystem >> workbenchImageGtBase: aWorkbenchImageGtBase [
	workbenchImageGtBase := aWorkbenchImageGtBase
]
