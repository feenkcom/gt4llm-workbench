"
I plan Delete: the folder of a work session whose image does not run goes to the trash and its row leaves the list, refusing to lose work that exists nowhere else.

My kind is {{gtMethod:GtLOperationKind class>>#delete}}, destructive and shown with its plan first; it journals in the workbench target's journal, since the folder goes. My steps: a guard on fresh state, read when the step runs and not from the monitor's latest probe ({{gtClass:GtLCheckDeletableAction}}), the work session's Beacon files kept ({{gtClass:GtLKeepBeaconFilesAction}}), the move to the trash ({{gtClass:GtLMoveSessionToTrashAction}}, the commit point), then the clean-up of {{gtClass:GtLDeleteFinishPlanner}}. The rules and texts are those of {{gtClass:GtLWorkSessionDeletion}}.

The work the Delete would lose (git work in repositories inside the folder, the image's own Epicea changes) is read once, when I plan. It is no fact of the plan's basis, because reading it scans repositories and the admission reads the basis again. Instead the plan shows that loss on the move, a person confirms it, and the guard, when it runs, refuses any loss the plan did not show. A caller that cannot confirm may run a Delete that loses nothing; one that would lose work is refused with that work ({{gtMethod:GtLDeletePlanner>>#refusalWithoutConfirmationOf:}}).
"
Class {
	#name : 'GtLDeletePlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLDeletePlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"The work that would be lost is read here, once, when the plan is made: the guard refuses work it did not show, and the move is marked as losing what it showed, of this work session. The Beacon files of the work session are kept before the move (no Beacon file is ever deleted)."

	| aDeletion theLostWork aMove |
	aDeletion := self deletionOf: aFacts.
	theLostWork := aDeletion shownLostWork.
	(aPlan add: (GtLCheckDeletableAction showing: theLostWork))
		role: #guard;
		intent: aDeletion guardIntent.
	aPlan add: GtLKeepBeaconFilesAction new.
	aMove := aPlan
			add: (GtLMoveSessionToTrashAction
					of: aFacts target workSession
					withAgentFolder: self withAgentFolder).
	aMove
		beCommitPoint;
		intent: (aDeletion moveIntentLosing: theLostWork).
	theLostWork
		ifNotEmpty: [ aMove
				beLosing: (GtLLoss
						what: ('; ' join: theLostWork)
						of: aFacts target id
						process: nil
						text: ('; ' join: theLostWork)) ].
	^ self
		addStepsOf: (GtLDeleteFinishPlanner
				withAgentFolder: self withAgentFolder
				trashed: (GtLOutputReference step: aMove index key: 'trashed'))
		to: aPlan
		for: aRequest
		from: aFacts
]

{ #category : 'planning' }
GtLDeletePlanner >> deletionOf: aFacts [
	^ GtLWorkSessionDeletion
		workSession: aFacts target workSession
		withAgentFolder: self withAgentFolder
]

{ #category : 'accessing' }
GtLDeletePlanner >> kindKey [
	^ #delete
]

{ #category : 'refusing' }
GtLDeletePlanner >> refusalWithoutConfirmationOf: anOperation [
	"A Delete is destructive, yet a caller that cannot confirm may run it when it loses no work: only the work its plan loses that exists nowhere else refuses it, as its move to trash says."

	anOperation steps
		ifEmpty: [ ^ 'its plan could not be made'
				, (anOperation buildProblem ifNil: [ '' ] ifNotNil: [ :aText | ': ' , aText ]) ].
	^ anOperation plan steps
		detect: [ :each | each losesWork notNil ]
		ifFound: [ :aPlanStep | 'it would lose work that exists nowhere else: ' , aPlanStep losesWork ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLDeletePlanner >> withAgentFolder [
	^ false
]
