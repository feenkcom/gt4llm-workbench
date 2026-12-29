"
I am the agent folder policy that runs the agent in a folder the user already has, at the path I keep.

The request refuses me until the path is chosen and names an existing folder ({{gtMethod:GtLExistingAgentFolderPolicy>>#problemsFor:}}). A Delete never deletes my folder: it removes only what the workbench wrote into it for the work session ({{gtMethod:GtLWorkSessionDeletion>>#cleanAgentFolder:}}).
"
Class {
	#name : 'GtLExistingAgentFolderPolicy',
	#superclass : 'GtLAgentFolderPolicy',
	#instVars : [
		'path'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'form' }
GtLExistingAgentFolderPolicy class >> formLabel [
	<gtLWorkbenchFormChoice: 30>
	^ 'Existing folder'
]

{ #category : 'persistence' }
GtLExistingAgentFolderPolicy class >> jsonType [
	^ 'existing'
]

{ #category : 'instance creation' }
GtLExistingAgentFolderPolicy class >> path: aPathString [
	^ self new path: aPathString
]

{ #category : 'form' }
GtLExistingAgentFolderPolicy class >> useFormText: aString in: aRequest [
	aRequest useExistingAgentFolder: aString
]

{ #category : 'accessing' }
GtLExistingAgentFolderPolicy >> existingFolderIn: aLayout [
	^ path ifNotNil: [ aLayout fileAt: path ]
]

{ #category : 'resolving' }
GtLExistingAgentFolderPolicy >> folderFor: aSessionDirectory layout: aLayout [
	^ aLayout fileAt: path
]

{ #category : 'form' }
GtLExistingAgentFolderPolicy >> formChoice [
	^ #existingFolder
]

{ #category : 'form' }
GtLExistingAgentFolderPolicy >> formText [
	^ path ifNil: [ '' ]
]

{ #category : 'form' }
GtLExistingAgentFolderPolicy >> hasFormText [
	^ true
]

{ #category : 'accessing' }
GtLExistingAgentFolderPolicy >> label [
	^ path
		ifNil: [ 'existing folder (not chosen)' ]
		ifNotNil: [ 'existing folder ' , path ]
]

{ #category : 'accessing' }
GtLExistingAgentFolderPolicy >> path [
	^ path
]

{ #category : 'accessing' }
GtLExistingAgentFolderPolicy >> path: aPathString [
	path := aPathString
]

{ #category : 'validating' }
GtLExistingAgentFolderPolicy >> problemsFor: aRequest [
	path ifNil: [ ^ {'choose the existing agent folder'} ].
	(aRequest workbench layout fileAt: path) isDirectory
		ifFalse: [ ^ {'the agent folder ' , path , ' does not exist'} ].
	^ #()
]

{ #category : 'converting' }
GtLExistingAgentFolderPolicy >> readSpecParameters: aDictionary [
	path := aDictionary at: 'path' ifAbsent: [ nil ]
]

{ #category : 'form' }
GtLExistingAgentFolderPolicy >> summaryText [
	^ 'folder ' , self formText
]

{ #category : 'converting' }
GtLExistingAgentFolderPolicy >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'path' put: path
]
