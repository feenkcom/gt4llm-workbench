"
I plan Retry: an incomplete work session, whose Create failed after its folder step, is provisioned and started again.

My kind is {{gtMethod:GtLOperationKind class>>#retry}}. From the facts of its descriptor I plan what the Create had left: the import of the conversation it did not bring in yet (conversationAwaitingImport), then the provisioning of the installation and the start of the image, as {{gtClass:GtLStartImagePlanner}} plans them, without the agent launch.

- I refuse while an earlier operation of the work session still owns a process that runs (an installer of an interrupted Create, say), so a Retry never provisions a folder that process still writes to; only that operation's Undo stops it.
- While the journals hold the last Create and the repair rule admits a repair of it, my plan repairs that Create ({{gtMethod:GtLOperationTarget>>#plan:repairsTheLastOperationOfKind:}}): it journals where the Create journaled, and once it ended done the Create's Undo is refused. When the rule does not admit it, the Retry is refused with the rule's reason; only when nothing of the Create is left to repair is the Retry a plain operation.
"
Class {
	#name : 'GtLRetryPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLRetryPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"The import a failed Create left to do, then the provisioning and the start, as Create would after its folder step; no agent launch. While the journals still hold the last Create and the repair rule admits it, the plan repairs that Create (GtLOperationTarget>>#plan:repairsTheLastOperationOfKind:): once the Retry ended done, Undo of the Create is refused."

	| aStart |
	(aFacts at: 'conversationAwaitingImport')
		ifNotNil: [ :aRecord |
			(self
				add: (GtLImportConversationAction with: (Dictionary new
								at: 'conversation' put: aRecord;
								yourself))
				to: aPlan
				from: aFacts) beCommitPoint ].
	aFacts at: 'imageSource'.
	aStart := GtLStartImagePlanner new.
	aStart addInstallationStepsTo: aPlan from: aFacts.
	aStart addStartStepsTo: aPlan from: aFacts.
	aFacts target plan: aPlan repairsTheLastOperationOfKind: #create.
	^ aPlan
]

{ #category : 'accessing' }
GtLRetryPlanner >> kindKey [
	^ #retry
]

{ #category : 'planning' }
GtLRetryPlanner >> ownedProcessRefusalFrom: aFacts [
	"Why the work session cannot be provisioned again yet: an earlier operation of it still owns a process that runs (the fact processesOwnedByEarlierOperations, so it is in the plan's basis), which only its Undo stops; or nil."

	^ (aFacts at: 'processesOwnedByEarlierOperations')
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theOwned | 
			GtLOperation
				refusalOfOwnedProcess: (theOwned first at: 'pid')
				of: (theOwned first at: 'operation') ]
]

{ #category : 'planning' }
GtLRetryPlanner >> refusalOf: aRequest from: aFacts [
	^ self ownedProcessRefusalFrom: aFacts
]
