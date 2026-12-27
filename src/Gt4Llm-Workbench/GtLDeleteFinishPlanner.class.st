"
I plan the steps of a Delete after its commit point, which only clean up what the work session leaves outside its folder in the trash.

My steps: the trust entry of the agent folder goes ({{gtClass:GtLRemoveTrustAction}}), the agent folder loses what the workbench wrote into it for this work session, and a folder the workbench created goes too for Delete with agent folder ({{gtClass:GtLCleanAgentFolderAction}}, {{gtClass:GtLDeleteAgentFolderAction}}), and the trashed folder is deleted with the monitor's measurements ({{gtClass:GtLDeleteTrashedFolderAction}}). Each step says what it will do for this work session.

{{gtClass:GtLDeletePlanner}} adds my steps after its move to the trash, naming the trashed folder by that step's output. When a Delete was cut after its commit point, the trash sweep runs my steps on the trashed folder itself ({{gtMethod:GtLWorkSessionDeletion>>#finishFrom:}}).
"
Class {
	#name : 'GtLDeleteFinishPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#instVars : [
		'withAgentFolder',
		'trashed'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLDeleteFinishPlanner class >> withAgentFolder: aBoolean trashed: aLocationOrOutputReference [
	^ self new setWithAgentFolder: aBoolean trashed: aLocationOrOutputReference
]

{ #category : 'planning' }
GtLDeleteFinishPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"Each step says what it will do for this work session, as the step decides it when it runs."

	| aDeletion |
	aDeletion := GtLWorkSessionDeletion
			workSession: aFacts target workSession
			withAgentFolder: withAgentFolder.
	(aPlan add: GtLRemoveTrustAction new) intent: aDeletion trustIntent.
	(aPlan
		add: (withAgentFolder
				ifTrue: [ GtLDeleteAgentFolderAction new ]
				ifFalse: [ GtLCleanAgentFolderAction new ]))
		intent: aDeletion agentFolderIntent.
	aPlan add: (GtLDeleteTrashedFolderAction trashed: trashed).
	^ aPlan
]

{ #category : 'accessing' }
GtLDeleteFinishPlanner >> kindKey [
	^ withAgentFolder ifTrue: [ #deleteWithAgentFolder ] ifFalse: [ #delete ]
]

{ #category : 'initialization' }
GtLDeleteFinishPlanner >> setWithAgentFolder: aBoolean trashed: aLocationOrOutputReference [
	withAgentFolder := aBoolean.
	trashed := aLocationOrOutputReference
]
