"
I am the agent folder policy that puts the agent folder inside the work session's folder, in a subfolder named Claude unless another name is given.

My folder goes with the work session's folder when it is deleted.
"
Class {
	#name : 'GtLInsideWorkSessionAgentFolderPolicy',
	#superclass : 'GtLAgentFolderPolicy',
	#instVars : [
		'folderName'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'form' }
GtLInsideWorkSessionAgentFolderPolicy class >> formLabel [
	<gtLWorkbenchFormChoice: 20>
	^ 'Inside the session folder'
]

{ #category : 'persistence' }
GtLInsideWorkSessionAgentFolderPolicy class >> jsonType [
	^ 'insideWorkSession'
]

{ #category : 'form' }
GtLInsideWorkSessionAgentFolderPolicy class >> useFormText: aString in: aRequest [
	aRequest useAgentFolderInsideTheWorkSession
]

{ #category : 'resolving' }
GtLInsideWorkSessionAgentFolderPolicy >> folderFor: aSessionDirectory layout: aLayout [
	^ aSessionDirectory / self folderName
]

{ #category : 'accessing' }
GtLInsideWorkSessionAgentFolderPolicy >> folderName [
	^ folderName ifNil: [ 'Claude' ]
]

{ #category : 'accessing' }
GtLInsideWorkSessionAgentFolderPolicy >> folderName: aString [
	folderName := aString
]

{ #category : 'accessing' }
GtLInsideWorkSessionAgentFolderPolicy >> formChoice [
	^ #insideWorkSession
]

{ #category : 'accessing' }
GtLInsideWorkSessionAgentFolderPolicy >> label [
	^ 'inside the work session: ' , self folderName
]

{ #category : 'converting' }
GtLInsideWorkSessionAgentFolderPolicy >> readSpecParameters: aDictionary [
	folderName := aDictionary at: 'folderName' ifAbsent: [ 'Claude' ]
]

{ #category : 'form' }
GtLInsideWorkSessionAgentFolderPolicy >> summaryText [
	^ 'folder inside the session folder'
]

{ #category : 'converting' }
GtLInsideWorkSessionAgentFolderPolicy >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'folderName' put: self folderName
]
