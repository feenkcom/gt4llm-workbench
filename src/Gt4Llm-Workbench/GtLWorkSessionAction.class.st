"
I am a typed action that acts on one work session: the work session of my step's target.

My subclasses are the steps of the plans of a work session's operation kinds, each with its own type and parameters. My step finds the work session when it runs ({{gtMethod:GtLAction>>#workSessionIn:}}), so a plan read back from the journal acts on the work session as it is then, never on an object kept from planning. The families:
- the workbench image's own steps of a start (reserving the ports, writing the startup script, recording the installation) and of the other kinds (Create's name and folder, Rename, the code policy, MCP services, reading the startup status again);
- the agent's actions ({{gtClass:GtLAgentAction}}), the steps of a Delete ({{gtClass:GtLDeletionAction}}), the steps an image source adds ({{gtClass:GtLImageSourceAction}}), and the steps of Refresh image and Update image, which act through {{gtClass:GtLImageRefresh}}.

{{gtMethod:GtLWorkSessionAction>>#codePolicyFrom:}} reads back the code policy a parameter holds, for the actions that take one.
"
Class {
	#name : 'GtLWorkSessionAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'testing' }
GtLWorkSessionAction class >> isAbstract [
	^ self == GtLWorkSessionAction
]

{ #category : 'private' }
GtLWorkSessionAction >> codePolicyFrom: aRecord [
	"The code policy aRecord holds, read back, or nil for none."

	| aPolicy |
	aRecord ifNil: [ ^ nil ].
	aPolicy := GtLRecordTypes new recordFrom: aRecord role: #codePolicy.
	aPolicy isResolved ifFalse: [ self error: aPolicy problem ].
	^ aPolicy
]
