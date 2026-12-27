"
I am what the operations of one workbench share: its runner, its targets, the capacity of running images and the lease as the monitor last noted it.

I am the workbench's {{gtClass:GtLOperationEnvironment}} ({{gtMethod:GtLWorkbench>>#operationEnvironment}}). My targets are the workbench target ({{gtClass:GtLWorkbenchTarget}}) and one {{gtClass:GtLWorkSessionTarget}} per work session. My host, clock, waiter, priority and scheduler are the workbench environment's, so examples drive operations with their fake host, fake clock and schedulers. A wait for an operation is refused in the UI process.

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
	"A random instance part in my ids (GtLOperationIds): a workbench made again on the same root in this VM session gives other ids than the ones its journals hold. My host is the workbench's (GtLWorkbenchEnvironment>>#host), the one the core's actions and the workbench's reach the operating system through."

	^ (self new
		setIds: (GtLOperationIds
				role: 'workbench'
				vmSession: aWorkbench operationVmSession
				instance: GtLOperationIds newInstance)
		host: aWorkbench environment host) setWorkbench: aWorkbench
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

	^ workbench environment host
]

{ #category : 'lease' }
GtLWorkbenchOperationEnvironment >> leaseHolderId [
	^ workbench lease holderId
]

{ #category : 'accessing' }
GtLWorkbenchOperationEnvironment >> now [
	^ workbench environment now
]

{ #category : 'targets' }
GtLWorkbenchOperationEnvironment >> plannerAt: aKindKey [
	"The core's planners, then a new one of the registry's kind aKindKey (GtLWorkbench>>#plannerAt:), of the workbench target or of a work session, so an interrupted operation of either can be planned again."

	^ (super plannerAt: aKindKey) ifNil: [ workbench plannerAt: aKindKey ]
]

{ #category : 'accessing' }
GtLWorkbenchOperationEnvironment >> priority [
	^ workbench settings backgroundPriority
]

{ #category : 'scheduling' }
GtLWorkbenchOperationEnvironment >> schedule: anOperation [
	"The workbench's scheduler: a background process, or an example's."

	workbench environment scheduler schedule: anOperation
]

{ #category : 'initialization' }
GtLWorkbenchOperationEnvironment >> setWorkbench: aWorkbench [
	workbench := aWorkbench.
	self waitRefusal: [ GtLWaitFailed refusalInTheActiveProcess ].
	self
		addCapacity: (GtLCapacity
				named: GtLWorkbench imageCapacityName
				limit: [ aWorkbench settings maxRunningImages ]
				running: [ (aWorkbench workSessions select: [ :each | each hasImageProcess ])
						collect: [ :each | each operationTarget id ] ]).
	workbenchTarget := GtLWorkbenchTarget environment: self.
	[ self noteLease: aWorkbench leaseFact ] on: Error do: [ :anError | anError return: nil ]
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

	^ (self targetAt: GtLWorkbenchTarget besideId)
		ifNil: [ GtLWorkbenchTarget besideTheWorkbenchTargetIn: self ]
]

{ #category : 'processes' }
GtLWorkbenchOperationEnvironment >> terminateTimeout [
	^ workbench settings terminateTimeout
]

{ #category : 'accessing' }
GtLWorkbenchOperationEnvironment >> waiter [
	^ workbench environment waiter
]

{ #category : 'accessing' }
GtLWorkbenchOperationEnvironment >> workbench [
	^ workbench
]

{ #category : 'accessing' }
GtLWorkbenchOperationEnvironment >> workbenchTarget [
	^ workbenchTarget
]
