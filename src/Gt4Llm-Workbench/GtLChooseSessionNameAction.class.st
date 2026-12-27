"
I am the step of Create that names the new work session before its folder is made.

The request's naming policy (my parameter namingPolicy, a record) picks a folder name from the title that no folder and no other work session of the workbench has. From this step on, every journal line of the Create names the work session, so a Create cut while it makes the folder is found among the work session's operations by Undo and Retry. My check is satisfied when the work session has its name already. {{gtClass:GtLCreatePlanner}} adds me.
"
Class {
	#name : 'GtLChooseSessionNameAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLChooseSessionNameAction class >> jsonType [
	^ 'session.chooseName'
]

{ #category : 'instance creation' }
GtLChooseSessionNameAction class >> namingPolicy: aNamingPolicy title: aTitle [
	^ self
		with: (Dictionary new
				at: 'namingPolicy' put: aNamingPolicy asSpecDictionary;
				at: 'title' put: aTitle;
				yourself)
]

{ #category : 'declaring' }
GtLChooseSessionNameAction class >> parameters [
	^ {GtLParameter named: #namingPolicy kind: #json.
		GtLParameter named: #title kind: #string}
]

{ #category : 'running' }
GtLChooseSessionNameAction >> checkIn: aStep [
	^ (self workSessionIn: aStep) name
		ifNil: [ GtLCheck needed: 'the work session has no name yet' ]
		ifNotNil: [ :aName | GtLCheck satisfied: 'the work session is named ' , aName ]
]

{ #category : 'accessing' }
GtLChooseSessionNameAction >> intent [
	^ 'names the work session before its folder is made, with a name no folder and no other work session has, so every later line of Create names it'
]

{ #category : 'accessing' }
GtLChooseSessionNameAction >> label [
	^ 'Choose the session name'
]

{ #category : 'accessing' }
GtLChooseSessionNameAction >> namingPolicy [
	"The naming policy my record holds, read back."

	| aPolicy |
	aPolicy := GtLRecordTypes new
			recordFrom: (self at: #namingPolicy)
			role: #namingPolicy.
	aPolicy isResolved ifFalse: [ self error: aPolicy problem ].
	^ aPolicy
]

{ #category : 'running' }
GtLChooseSessionNameAction >> performIn: aStep [
	(self workSessionIn: aStep)
		chooseNameWith: self namingPolicy
		title: ((self at: #title) ifNil: [ '' ])
		in: aStep
]
