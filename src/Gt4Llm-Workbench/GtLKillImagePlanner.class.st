"
I plan Kill image: KILL to the agent image's process tree, which ends it without saving.

My kind is {{gtMethod:GtLOperationKind class>>#killImage}}, destructive. The kill ({{gtClass:GtLKillImageAction}}, the commit point) goes only to the process the plan is for, by pid and start time, and no lifecycle hook runs before it. The image is never saved, but the own work that Epicea had written is kept for the next start, as after a quit without saving ({{gtClass:GtLEndImagePlanner}}); only changes Epicea had not written are lost.
"
Class {
	#name : 'GtLKillImagePlanner',
	#superclass : 'GtLEndImagePlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLKillImagePlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"A kill keeps the own work Epicea had written, as a quit without saving does; only what Epicea had not written yet is lost."

	| anIdentity aKill |
	anIdentity := self identityFrom: aFacts.
	aKill := self
			add: (GtLKillImageAction identity: anIdentity)
			to: aPlan
			from: aFacts.
	aKill beCommitPoint.
	(aFacts at: 'unsavedWorkReadable')
		ifTrue: [ aKill
				intent: 'sends KILL to the image process tree, only to a confirmed identity (pid and start time); the image is never saved: its own work that Epicea wrote ('
						, (self unsavedChangesTextFrom: aFacts)
						, ') is kept for its next start by the last step; only changes Epicea had not written yet are lost' ]
		ifFalse: [ aKill
				intent: 'sends KILL to the image process tree, only to a confirmed identity (pid and start time); the image is never saved: its unsaved work is lost ('
						, (self unsavedChangesTextFrom: aFacts) , ')';
				beLosing: (self unsavedWorkLossOf: anIdentity from: aFacts) ].
	self
		addWaitForExitTo: aPlan
		for: anIdentity
		from: aFacts.
	self addKeepUnsavedWorkTo: aPlan from: aFacts.
	^ aPlan
]

{ #category : 'accessing' }
GtLKillImagePlanner >> kindKey [
	^ #killImage
]
