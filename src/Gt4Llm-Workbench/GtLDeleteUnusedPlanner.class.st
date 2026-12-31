"
I plan Delete unused: a Delete of each work session nobody used since a date, as children of one operation on the workbench target.

My kind is {{gtMethod:GtLOperationKind class>>#deleteUnused}} ({{gtMethod:GtLWorkbench>>#deleteUnusedSince:}}). One best-effort step per work session the request names ({{gtClass:GtLRunWorkSessionChildAction}}): when it runs, it checks again that the work session is still unused, then plans and submits its Delete from fresh facts. My steps show no loss, so their children are not confirmed and Delete unused never loses work: a Delete that would lose some is refused with what it would lose, and its step says so. Each child is waited for at most the Stop all timeout, then cancelled; the trash sweep finishes what it moved.
"
Class {
	#name : 'GtLDeleteUnusedPlanner',
	#superclass : 'GtLWorkbenchPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLDeleteUnusedPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"aRequest names the work sessions by their id, and the time since which they were not used (unusedSince), which each child step checks again before its Delete. My steps show no loss, so a child Delete that would lose work is refused with what it would lose. A child Delete is waited for at most the Stop all timeout, which bounds the operations of the workbench target: an unused work session runs no process, so its Delete renames its folder into the trash and deletes it there; should that take longer, the Delete is cancelled and the trash sweep finishes what it moved."

	| aWorkbench aSince |
	aWorkbench := self workbenchOf: aFacts.
	aSince := aRequest at: 'unusedSince' ifAbsent: [ nil ].
	(aRequest at: 'workSessions')
		do: [ :anId | 
			(aWorkbench workSessionWithId: anId ifNone: [ nil ])
				ifNotNil: [ :aWorkSession | 
					| anAction |
					anAction := GtLRunWorkSessionChildAction
							kind: #delete
							of: aWorkSession
							losing: #()
							preview: 'moves its folder to the trash, unless that loses work'
							timeout: aWorkbench settings stopAllTimeout.
					aSince ifNotNil: [ anAction at: #unusedSince put: aSince ].
					(aPlan add: anAction) beBestEffort ] ].
	^ aPlan
]

{ #category : 'accessing' }
GtLDeleteUnusedPlanner >> kindKey [
	^ #deleteUnused
]

{ #category : 'accessing' }
GtLDeleteUnusedPlanner >> label [
	^ 'Delete unused work sessions'
]
