"
I am the outside world of one workbench: what it reads of the machine and the services it acts through.

Each part is a seam, a place where an example or a client puts a fake in place of the real thing, so that examples run a workbench without processes, images or network.

My seams: the host ({{gtClass:GtLHost}}: the operating system as the workbench uses it), the port probe, the clock ({{gtClass:GtLWorkbenchClock}}), the waiter, the id generator ({{gtClass:GtLIdGenerator}}), the control channel connector ({{gtClass:GtLChannelConnector}}), the operation scheduler, the package exporter and what the workbench image knows of its GT ({{gtClass:GtLWorkbenchImageGtBase}}). I also answer the agent home (the home of the account the image runs as, not its HOME variable), the inherited environment variables, the VM session id, the private directory for files with secret values and the workbench image's installation folder.

What I read of the machine is read once per image start, and a copy of the image reads it again where it runs ({{gtMethod:GtLWorkbenchEnvironment>>#resetAfterImageStart}}); a value an example or a client gives ({{gtMethod:GtLWorkbenchEnvironment>>#given:put:}}) stays.
"
Class {
	#name : 'GtLWorkbenchEnvironment',
	#superclass : 'Object',
	#instVars : [
		'portProbe',
		'clock',
		'waiter',
		'idGenerator',
		'channelConnector',
		'scheduler',
		'vmSessionId',
		'packageExporter',
		'workbenchImageGtBase',
		'machineState',
		'givenState'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> agentHome [
	"The home of the account the image runs as, from the host's account database: a copied, headless or CI workbench image may run with another HOME. Only a host without that database falls back to the image's home."

	^ self
		givenAt: #agentHome
		orRead: [ self host account homePath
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
GtLWorkbenchEnvironment >> host [
	"The operating system as the workbench uses it (GtLHost): processes, files, the shell of its scripts and hooks, the default terminal, the layout and download names of GT, the account. The one a client gives (host:), else the host of this VM (GtLHost class>>current)."

	^ self givenAt: #host orRead: [ GtLHost current ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> host: aHost [
	self given: #host put: aHost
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
GtLWorkbenchEnvironment >> now [
	^ self clock now
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> packageExporter [
	"Exports the packages a fresh agent image loads (GtLPackageExporter); examples fake it where the export is not their subject."

	^ packageExporter ifNil: [ packageExporter := GtLPackageExporter new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> packageExporter: aPackageExporter [
	packageExporter := aPackageExporter
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> portProbe [
	^ portProbe ifNil: [ portProbe := self host ports ]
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
		orRead: [ FileLocator temp asFileReference / self host account privateDirectoryName ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> privateDirectory: aDirectory [
	self given: #privateDirectory put: aDirectory
]

{ #category : 'session management' }
GtLWorkbenchEnvironment >> resetAfterImageStart [
	"A snapshot keeps what the saving image read of its machine: its environment variables (HOME, PATH, ...), the account's home, the image's folder, the temp folder and the host. This start reads them again; what an example or a client gave (given:put:) stays."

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
	"The VM session of this image: a copy of a workbench image runs the same objects in another VM session."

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

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> workbenchImageDirectory [
	"The installation of the workbench image, whose release the work sessions are compared with."

	^ self
		givenAt: #workbenchImageDirectory
		orRead: [ FileLocator imageDirectory asFileReference ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> workbenchImageDirectory: aDirectory [
	self given: #workbenchImageDirectory put: aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> workbenchImageGtBase [
	^ workbenchImageGtBase ifNil: [ workbenchImageGtBase := GtLWorkbenchImageGtBase current ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> workbenchImageGtBase: aWorkbenchImageGtBase [
	workbenchImageGtBase := aWorkbenchImageGtBase
]
