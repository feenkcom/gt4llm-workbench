"
I am the agent folder policy that puts the agent folder inside the work session's folder, under folderName; it is deleted with the work session.
"
Class {
	#name : 'GtLInsideSessionAgentFolderPolicy',
	#superclass : 'GtLAgentFolderPolicy',
	#instVars : [
		'folderName'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'persistence' }
GtLInsideSessionAgentFolderPolicy class >> jsonType [
	^ 'insideSession'
]

{ #category : 'resolving' }
GtLInsideSessionAgentFolderPolicy >> folderFor: aSessionDirectory layout: aLayout [
	^ aSessionDirectory / self folderName
]

{ #category : 'accessing' }
GtLInsideSessionAgentFolderPolicy >> folderName [
	^ folderName ifNil: [ 'Claude' ]
]

{ #category : 'accessing' }
GtLInsideSessionAgentFolderPolicy >> folderName: aString [
	folderName := aString
]

{ #category : 'accessing' }
GtLInsideSessionAgentFolderPolicy >> formChoice [
	^ #insideSession
]

{ #category : 'accessing' }
GtLInsideSessionAgentFolderPolicy >> label [
	^ 'inside the session: ' , self folderName
]

{ #category : 'converting' }
GtLInsideSessionAgentFolderPolicy >> readSpecParameters: aDictionary [
	folderName := aDictionary at: 'folderName' ifAbsent: [ 'Claude' ]
]

{ #category : 'converting' }
GtLInsideSessionAgentFolderPolicy >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'folderName' put: self folderName
]
