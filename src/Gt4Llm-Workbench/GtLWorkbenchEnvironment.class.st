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
		'agentHome',
		'scheduler',
		'inheritedEnvironment',
		'vmSessionId',
		'epicea',
		'privateDirectory',
		'managerDirectory',
		'packageExporter',
		'platform',
		'managerGtBase'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> agentHome [
	"The home of the account the image runs as, from the platform's account database: a copied, headless or CI manager image may run with another HOME. Only a platform without that database falls back to the image's home."

	^ agentHome
		ifNil: [ agentHome := self platform accountHomePath
					ifNil: [ FileLocator home asFileReference ]
					ifNotNil: [ :aPath | aPath asFileReference ] ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> agentHome: aDirectory [
	agentHome := aDirectory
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
GtLWorkbenchEnvironment >> idGenerator [
	^ idGenerator ifNil: [ idGenerator := GtLIdGenerator new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> idGenerator: anIdGenerator [
	idGenerator := anIdGenerator
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> inheritedEnvironment [
	^ inheritedEnvironment
		ifNil: [ inheritedEnvironment := Smalltalk os environment asDictionary ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> inheritedEnvironment: aDictionary [
	inheritedEnvironment := aDictionary
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> managerDirectory [
	"The installation of the manager image, whose release the work sessions are compared with."

	^ managerDirectory
		ifNil: [ managerDirectory := FileLocator imageDirectory asFileReference ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> managerDirectory: aDirectory [
	managerDirectory := aDirectory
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

	^ platform ifNil: [ platform := GtLPlatform forOSPlatform: OSPlatform current ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> platform: aPlatform [
	platform := aPlatform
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

	^ privateDirectory
		ifNil: [ privateDirectory := FileLocator temp asFileReference
					/ self platform privateDirectoryName ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> privateDirectory: aDirectory [
	privateDirectory := aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> processRunner [
	^ processRunner ifNil: [ processRunner := GtLProcessRunner new ]
]

{ #category : 'accessing' }
GtLWorkbenchEnvironment >> processRunner: aProcessRunner [
	processRunner := aProcessRunner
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
