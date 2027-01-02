"
I am the rule of a spec that says where the agent folder of a work session is: the folder the agent runs in, with its instructions and configuration.

I am a strategy, persisted as a typed record of the role agentFolderPolicy, and Create resolves me once the work session's folder is named: the spec then keeps the folder itself ({{gtMethod:GtLAgentFolderPolicy>>#folderFor:layout:}}). My subclasses are the four choices of the New session form ({{gtClass:GtLAgentFolderFieldElement}}), each offered by its class-side formLabel: {{gtClass:GtLNewAgentFolderPolicy}} (the default), {{gtClass:GtLInsideWorkSessionAgentFolderPolicy}}, {{gtClass:GtLSharedAgentFolderPolicy}} and {{gtClass:GtLExistingAgentFolderPolicy}}. A folder of a work session's own follows its configuration at every start; a shared or existing folder is written once and again only by Refresh configuration ({{gtMethod:GtLAgentFolderPolicy>>#writesConfigurationAtEveryStart}}). What a Delete does with the folder is decided by {{gtClass:GtLWorkSessionDeletion}}.
"
Class {
	#name : 'GtLAgentFolderPolicy',
	#superclass : 'GtLTypedRecord',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'testing' }
GtLAgentFolderPolicy class >> isAbstract [
	^ self == GtLAgentFolderPolicy
]

{ #category : 'persistence' }
GtLAgentFolderPolicy class >> jsonRole [
	^ #agentFolderPolicy
]

{ #category : 'form' }
GtLAgentFolderPolicy class >> useFormText: aString in: aRequest [
	"How the form's choice of my class, with the text of its field, edits aRequest."

	^ self subclassResponsibility
]

{ #category : 'configuration' }
GtLAgentFolderPolicy >> configurationUpdateText [
	"When the workbench writes the agent configuration into my folder, as the Overview says it."

	^ self writesConfigurationAtEveryStart
		ifTrue: [ 'written at every start' ]
		ifFalse: [ 'written once; Refresh configuration writes it again' ]
]

{ #category : 'accessing' }
GtLAgentFolderPolicy >> existingFolderIn: aLayout [
	^ nil
]

{ #category : 'resolving' }
GtLAgentFolderPolicy >> folderFor: aSessionDirectory layout: aLayout [
	self subclassResponsibility
]

{ #category : 'form' }
GtLAgentFolderPolicy >> formChoice [
	^ #otherFolder
]

{ #category : 'form' }
GtLAgentFolderPolicy >> formText [
	^ ''
]

{ #category : 'form' }
GtLAgentFolderPolicy >> hasFormText [
	"Whether the form asks for a text with my choice (a path)."

	^ false
]

{ #category : 'testing' }
GtLAgentFolderPolicy >> isDefault [
	^ false
]

{ #category : 'testing' }
GtLAgentFolderPolicy >> isShared [
	"Whether I name a shared agent folder the workbench makes, which no Delete deletes."

	^ false
]

{ #category : 'form' }
GtLAgentFolderPolicy >> summaryText [
	"The Agent folder section's line for me."

	^ self label
]

{ #category : 'configuration' }
GtLAgentFolderPolicy >> writesConfigurationAtEveryStart [
	"Whether a start renders the agent configuration again (GtLRenderAgentConfigurationAction>>#checkIn:): a folder made for one work session follows its instructions and skill pages at every start; a shared or existing folder, which other work sessions or the user may use too, is written once and written again only by Refresh configuration."

	^ true
]
