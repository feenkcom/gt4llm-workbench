"
I am what the operations of one workbench share: its runner, its targets, the running limit of images and the lease as the monitor last noted it.

I am the workbench's {{gtClass:GtLOperationEnvironment}} ({{gtMethod:GtLWorkbench>>#operationEnvironment}}). My targets are the workbench target ({{gtClass:GtLWorkbenchOperationTarget}}) and one {{gtClass:GtLWorkSessionOperationTarget}} per work session. My host, clock, poller and scheduler are the workbench system's (the scheduler's priority is the workbench's background priority), so examples drive operations with their fake host, fake clock and schedulers. A wait for an operation is refused in the UI process.

{{gtMethod:GtLWorkbenchOperationEnvironment>>#plannerAt:}} finds the planner of a kind through the workbench's registry, so the core can plan an interrupted operation of a work session or of the workbench again. My ids carry a random part, so a workbench made again on the same root in the same VM session never takes the ids its journals hold already.
"
Class {
	#name : 'GtLWorkbenchOperationEnvironment',
	#superclass : 'GtLOperationEnvironment',
	#instVars : [
		'workbench',
		'workbenchTarget'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLWorkbenchOperationEnvironment class >> workbench: aWorkbench [
	"A random instance part in my ids (GtLOperationIds): a workbench made again on the same root in this VM session gives other ids than the ones its journals hold. My host is the workbench's (GtLWorkbenchSystem>>#host), the one the core's actions and the workbench's reach the operating system through."

	^ (self new
		setIds: (GtLOperationIds
				role: 'workbench'
				vmSession: aWorkbench operationVmSession
				instance: GtLOperationIds newInstance)
		host: aWorkbench system host) setWorkbench: aWorkbench
]

{ #category : 'locations' }
GtLWorkbenchOperationEnvironment >> folderOfRoot: aName [
	"The root workbench is my workbench's folder (GtLWorkbench>>#locationOf:)."

	^ aName = 'workbench'
		ifTrue: [ workbench layout root ]
		ifFalse: [ nil ]
]

{ #category : 'accessing' }
GtLWorkbenchOperationEnvironment >> host [
	"The workbench's host, asked of its environment each time (an example or a client may give another one after I am made); my image record keeps the one I was made with until the next VM session."

	^ workbench system host
]

{ #category : 'lease' }
GtLWorkbenchOperationEnvironment >> leaseHolderId [
	^ workbench lease holderId
]

{ #category : 'problems' }
GtLWorkbenchOperationEnvironment >> noteError: aText of: anOperation [
	workbench monitor noteError: anOperation label , ': ' , aText
]

{ #category : 'accessing' }
GtLWorkbenchOperationEnvironment >> now [
	^ workbench system now
]

{ #category : 'targets' }
GtLWorkbenchOperationEnvironment >> plannerAt: aKindKey [
	"The core's planners, then a new one of the registry's kind aKindKey (GtLWorkbench>>#plannerAt:), of the workbench target or of a work session, so an interrupted operation of either can be planned again."

	^ (super plannerAt: aKindKey) ifNil: [ workbench plannerAt: aKindKey ]
]

{ #category : 'accessing' }
GtLWorkbenchOperationEnvironment >> poller [
	^ workbench system poller
]

{ #category : 'scheduling' }
GtLWorkbenchOperationEnvironment >> scheduler [
	"The workbench system's, asked each time, so an example that gives its own scheduler after I am made drives my operations."

	^ workbench system scheduler
]

{ #category : 'initialization' }
GtLWorkbenchOperationEnvironment >> setWorkbench: aWorkbench [
	"The scheduler's processes run at the workbench's background priority (a setting)."

	workbench := aWorkbench.
	self waitRefusal: [ GtLWaitFailed refusalInTheActiveProcess ].
	aWorkbench system scheduler
		priority: [ aWorkbench settings backgroundPriority ].
	self
		addRunningLimit: (GtLRunningLimit
				named: GtLWorkbench imageRunningLimitName
				limit: [ aWorkbench settings maxRunningImages ]
				running: [ (aWorkbench workSessions select: [ :each | each hasImageProcess ])
						collect: [ :each | each operationTarget id ] ]).
	self runner admission addRules: aWorkbench admissionRules ofClient: 'workbench'.
	workbenchTarget := GtLWorkbenchOperationTarget environment: self.
	[ self noteLease: aWorkbench leaseReading ]
		on: Error
		do: [ :anError | anError return: nil ]
]

{ #category : 'lease' }
GtLWorkbenchOperationEnvironment >> startNewVmSession: aVmSession [
	"My image record names this start's process, as the host of this start tells it."

	host := self host.
	super startNewVmSession: aVmSession
]

{ #category : 'targets' }
GtLWorkbenchOperationEnvironment >> stopAllTarget [
	"The target Stop all runs on beside an operation that holds the workbench target and did not end after its cancel; its journal is the workbench target's."

	^ (self targetAt: GtLWorkbenchOperationTarget besideId)
		ifNil: [ GtLWorkbenchOperationTarget besideTheWorkbenchTargetIn: self ]
]

{ #category : 'processes' }
GtLWorkbenchOperationEnvironment >> terminateTimeout [
	^ workbench settings terminateTimeout
]

{ #category : 'accessing' }
GtLWorkbenchOperationEnvironment >> workbench [
	^ workbench
]

{ #category : 'accessing' }
GtLWorkbenchOperationEnvironment >> workbenchTarget [
	^ workbenchTarget
]
