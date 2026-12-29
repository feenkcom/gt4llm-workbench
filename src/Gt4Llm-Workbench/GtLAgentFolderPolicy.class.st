"
I am the rule of a spec that says where the agent folder of a work session is: the folder the agent runs in, with its instructions and configuration.

I am a strategy, persisted as a typed record of the role agentFolderPolicy, and Create resolves me once the work session's folder is named: the spec then keeps the folder itself ({{gtMethod:GtLAgentFolderPolicy>>#folderFor:layout:}}). My subclasses are the three choices of the New session form ({{gtClass:GtLAgentFolderFieldElement}}), each offered by its class-side formLabel: {{gtClass:GtLNewAgentFolderPolicy}} (the default), {{gtClass:GtLInsideWorkSessionAgentFolderPolicy}} and {{gtClass:GtLExistingAgentFolderPolicy}}. What a Delete does with the folder is decided by {{gtClass:GtLWorkSessionDeletion}}.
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

{ #category : 'form' }
GtLAgentFolderPolicy >> summaryText [
	"The Agent folder section's line for me."

	^ self label
]
