"
I am the error launchWorkSession answers when no profile has the name its profileName gives: my profileName is that name, and my errorMessage says where the profile names come from (listProfiles). Nothing is created.
"
Class {
	#name : 'GtLWorkbenchMcpUnknownProfile',
	#superclass : 'GtLWorkbenchMcpToolProblem',
	#instVars : [
		'profileName'
	],
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'instance creation' }
GtLWorkbenchMcpUnknownProfile class >> profileName: aName [
	^ self new
		profileName: aName;
		errorMessage: 'no profile is named ' , aName printString
				, ': listProfiles answers the profile names';
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchMcpUnknownProfile >> profileName [
	^ profileName
]

{ #category : 'accessing' }
GtLWorkbenchMcpUnknownProfile >> profileName: aString [
	profileName := aString
]

{ #category : 'magritte' }
GtLWorkbenchMcpUnknownProfile >> profileNameDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Profile name';
		accessor: #profileName
]
