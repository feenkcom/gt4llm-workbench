"
I am an agent kind that is a coding agent's command-line program: I hold its own settings (a GtLAgentSettings subclass), which become the flags and ACP entries of a launch, and its sign-in type (a setup under my subclass's signInTypeRoot), which the workbench offers by the setting signInTypesSettingKey. What runs the same for each such agent is here: completing the sign-in type, the notes of one no longer offered, the command lines of a launch and their records; my subclasses say what their agent reads and writes.
"
Class {
	#name : 'GtLCodingAgentKind',
	#superclass : 'GtLAgentKind',
	#instVars : [
		'settings',
		'setup'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLCodingAgentKind class >> isAbstract [
	^ self == GtLCodingAgentKind
]

{ #category : 'tools' }
GtLCodingAgentKind class >> isOfferedByTheTools [
	^ self isAbstract not
]

{ #category : 'launching' }
GtLCodingAgentKind >> acpRequestEntries [
	^ self settings acpRequestEntriesFor: self setup
]

{ #category : 'testing' }
GtLCodingAgentKind >> actsWithoutAsking [
	^ self settings actsWithoutAsking
]

{ #category : 'environment' }
GtLCodingAgentKind >> addVariablesTo: anAgentEnvironment [
	"A profile's template has no sign-in type yet, so no variables of one."

	setup ifNotNil: [ setup addVariablesTo: anAgentEnvironment ]
]

{ #category : 'launching' }
GtLCodingAgentKind >> commandLineFor: aRun conversation: aConversation in: aWorkSession resume: aBoolean [
	^ self
		commandLineFor: aRun
		conversation: aConversation
		in: aWorkSession
		resume: aBoolean
		typing: aRun prompt
]

{ #category : 'launching' }
GtLCodingAgentKind >> commandLineFor: aRun conversation: aConversation in: aWorkSession resume: aBoolean typing: aPrompt [
	"The command line that starts my agent for aRun, with aPrompt as its first prompt when it is not empty."

	^ self subclassResponsibility
]

{ #category : 'initialization' }
GtLCodingAgentKind >> completeIn: aWorkbench environment: anAgentEnvironmentOrNil [
	"A kind without a sign-in type, such as a profile's template, gets its first one (newSetupIn:environment:), once; the sign-in type then takes what it lacks from the workbench, each time."

	setup
		ifNil: [ setup := self newSetupIn: aWorkbench environment: anAgentEnvironmentOrNil ].
	setup completeIn: aWorkbench
]

{ #category : 'environment' }
GtLCodingAgentKind >> environmentEntries [
	^ self settings environmentEntries
]

{ #category : 'views' }
GtLCodingAgentKind >> inspectableSetupFor: aSpec in: aWorkbench [
	"What a work session's Overview and header open for my setup."

	^ setup
]

{ #category : 'initialization' }
GtLCodingAgentKind >> newSetupIn: aWorkbench environment: anAgentEnvironmentOrNil [
	"The first sign-in type the workbench offers (the setting signInTypesSettingKey), for an agent of anAgentEnvironmentOrNil."

	^ (aWorkbench offeredSignInTypeClassesOf: self class) first new
]

{ #category : 'validating' }
GtLCodingAgentKind >> notOfferedNotesIn: aWorkbench [
	"A type the workbench no longer offers stays valid: a profile, a script or an older work session keeps it."

	(self signInTypeIsOfferedIn: aWorkbench) ifTrue: [ ^ #() ].
	^ {'the ' , self class signInTypeNoun , ' ' , setup label , ' is '
			, self class notOfferedText , ' (the setting '
			, self class signInTypesSettingKey , '): Create still uses it'}
]

{ #category : 'validating' }
GtLCodingAgentKind >> problemsFor: aContext [
	"A profile's template has no sign-in type yet: the request that completes it checks the one it takes."

	^ (self settings problemsFor: aContext)
		, (setup ifNil: [ #() ] ifNotNil: [ setup problemsFor: aContext ])
]

{ #category : 'converting' }
GtLCodingAgentKind >> readSpecParameters: aDictionary [
	super readSpecParameters: aDictionary.
	settings := self settingsClass
			fromSpecDictionary: (aDictionary at: 'settings' ifAbsent: [ nil ]).
	setup := self class signInTypeRoot
			fromSpecDictionary: (aDictionary at: 'setup' ifAbsent: [ nil ])
]

{ #category : 'acp' }
GtLCodingAgentKind >> runsThroughAcp [
	^ true
]

{ #category : 'accessing' }
GtLCodingAgentKind >> settings [
	^ settings ifNil: [ settings := self settingsClass new ]
]

{ #category : 'accessing' }
GtLCodingAgentKind >> settings: anAgentSettings [
	settings := anAgentSettings
]

{ #category : 'accessing' }
GtLCodingAgentKind >> settingsClass [
	"The class of my agent's own settings."

	^ self subclassResponsibility
]

{ #category : 'converting' }
GtLCodingAgentKind >> settingsDictionaryForARun [
	^ self settings asSpecDictionary
]

{ #category : 'accessing' }
GtLCodingAgentKind >> setup [
	"The sign-in type; nil until a request completes me (completeIn:), so a profile's template stores none."

	^ setup
]

{ #category : 'accessing' }
GtLCodingAgentKind >> setup: aSetup [
	setup := aSetup
]

{ #category : 'sign-in types' }
GtLCodingAgentKind >> setupShortTextFor: aSpec in: aWorkbench [
	^ setup shortLabel
]

{ #category : 'sign-in types' }
GtLCodingAgentKind >> signInSummaryIn: aWorkbench [
	"How the agent's section of the New session form sums up my sign-in type."

	^ (self signInTypeIsOfferedIn: aWorkbench)
		ifTrue: [ setup formSummary ]
		ifFalse: [ setup formSummary , ' · ' , self class notOfferedText ]
]

{ #category : 'sign-in types' }
GtLCodingAgentKind >> signInTypeIsOfferedIn: aWorkbench [
	^ setup isNil
		or: [ (aWorkbench offeredSignInTypeClassesOf: self class) includes: setup class ]
]

{ #category : 'sign-in types' }
GtLCodingAgentKind >> signInTypeTextIn: aWorkbenchOrNil [
	setup
		ifNil: [ ^ 'the first ' , self class signInTypeNoun , ' the workbench offers' ].
	^ (aWorkbenchOrNil notNil
		and: [ (self signInTypeIsOfferedIn: aWorkbenchOrNil) not ])
		ifTrue: [ setup label , ' (' , self class notOfferedText , ')' ]
		ifFalse: [ setup label ]
]

{ #category : 'printing' }
GtLCodingAgentKind >> summaryText [
	^ self label , ' · ' , (self signInTypeTextIn: nil) , ' · '
		, self settings summaryText
]

{ #category : 'launching' }
GtLCodingAgentKind >> terminalCommandLineFor: aRun conversation: aConversation in: aWorkSession resume: aBoolean [
	^ self
		commandLineFor: aRun
		conversation: aConversation
		in: aWorkSession
		resume: aBoolean
		typing: (self terminalPromptOf: aRun in: aWorkSession)
]

{ #category : 'environment' }
GtLCodingAgentKind >> variablesOriginLabel [
	^ setup ifNil: [ super variablesOriginLabel ] ifNotNil: [ setup originLabel ]
]

{ #category : 'converting' }
GtLCodingAgentKind >> writeSpecParametersTo: aDictionary [
	"A template's kind without a sign-in type has no setup key."

	super writeSpecParametersTo: aDictionary.
	aDictionary at: 'settings' put: self settings asSpecDictionary.
	setup ifNotNil: [ aDictionary at: 'setup' put: setup asSpecDictionary ]
]
