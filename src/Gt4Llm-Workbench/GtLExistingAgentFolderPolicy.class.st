"
I am the agent folder policy that uses an existing folder at path; the folder is never deleted with the work session.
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

{ #category : 'persistence' }
GtLExistingAgentFolderPolicy class >> jsonType [
	^ 'existing'
]

{ #category : 'instance creation' }
GtLExistingAgentFolderPolicy class >> path: aPathString [
	^ self new path: aPathString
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

{ #category : 'converting' }
GtLExistingAgentFolderPolicy >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'path' put: path
]
