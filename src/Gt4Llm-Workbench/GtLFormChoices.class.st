"
I find the choices that a hierarchy of strategy classes offers to the New session form.

So a new strategy appears in the form and is accepted by the request without editing either. A class offers itself by defining its own class-side formLabel with a `<gtLWorkbenchFormChoice: n>` pragma (n orders the choices); its instances answer the key of the choice with formChoice. {{gtMethod:GtLFormChoices class>>#choicesUnder:}} answers them as choice -> label (image sources, run modes, agent kinds, setup types, code policies, MCP delivery, MCP server configurations), {{gtMethod:GtLFormChoices class>>#classUnder:at:}} finds the class of a choice, and {{gtMethod:GtLFormChoices class>>#refusalOf:under:named:}} says why a request refuses a choice that is not offered. {{gtMethod:GtLFormChoices class>>#toggleGroupOf:id:onSelect:}} builds the form's row of toggles for a list of choices.
"
Class {
	#name : 'GtLFormChoices',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'querying' }
GtLFormChoices class >> choicesUnder: aClass [
	^ (self classesUnder: aClass)
		collect: [ :each | each new formChoice -> each formLabel ]
]

{ #category : 'querying' }
GtLFormChoices class >> classUnder: aClass at: aChoice [
	^ (self classesUnder: aClass) detect: [ :each | each new formChoice = aChoice ]
]

{ #category : 'querying' }
GtLFormChoices class >> classUnder: aClass at: aChoice ifNone: aBlock [
	^ (self classesUnder: aClass)
		detect: [ :each | each new formChoice = aChoice ]
		ifNone: aBlock
]

{ #category : 'querying' }
GtLFormChoices class >> classesUnder: aClass [
	^ ((aClass withAllSubclasses
		select: [ :each | each class includesSelector: #formLabel ])
		asSortedCollection: [ :a :b | (self orderOf: a) <= (self orderOf: b) ])
		asArray
]

{ #category : 'querying' }
GtLFormChoices class >> keyText: aKey [
	"A choice's key as a refusal names it: the name a script or a tool call gives, without Smalltalk's # of a symbol."

	^ aKey isSymbol ifTrue: [ aKey asString ] ifFalse: [ aKey printString ]
]

{ #category : 'private' }
GtLFormChoices class >> orderOf: aClass [
	^ (aClass class >> #formLabel pragmaAt: #gtLWorkbenchFormChoice:) arguments
		first
]

{ #category : 'querying' }
GtLFormChoices class >> refusalOf: aChoice among: theChoices named: aName [
	"Why a request refuses a choice that is not among theChoices (key -> label)."

	^ 'no ' , aName , ' is offered as ' , (self keyText: aChoice)
		, ': choose one of '
		, (', ' join: (theChoices collect: [ :each | self keyText: each key ]))
]

{ #category : 'querying' }
GtLFormChoices class >> refusalOf: aChoice under: aClass named: aName [
	"Why a request refuses a choice no class under aClass offers."

	^ self
		refusalOf: aChoice
		among: (self choicesUnder: aClass)
		named: aName
]

{ #category : 'form elements' }
GtLFormChoices class >> select: aKey in: aToggleGroup [
	"Activates the toggle of aKey, as toggleGroupOf:id:onSelect: named it, and no other."

	| anId |
	anId := (aToggleGroup id asSymbol , '-' , aKey asString) asSymbol.
	(aToggleGroup query // BrToggle) all
		do: [ :each | each activated: each id asSymbol = anId ]
]

{ #category : 'form elements' }
GtLFormChoices class >> toggleGroupOf: theChoices id: anId onSelect: aBlock [
	"One toggle per choice key -> label; each toggle's id is the group's id and the choice's key (claude-effort-high), and aBlock gets the key of the toggle activated. The toggles are one box, as the other choices of the form, and flow onto the next line in a narrow pane."

	^ BrToggleGroup new
		aptitude: BrGlamorousToggleGroupAptitude new;
		layout: BlFlowLayout horizontal;
		hMatchParent;
		vFitContent;
		id: anId;
		margin: (BlInsets bottom: 4);
		addToggles: (theChoices
				collect: [ :aChoice | 
					BrToggle new
						aptitude: BrGlamorousToggleWithLabelAptitude new;
						label: aChoice value;
						id: (anId , '-' , aChoice key asString) asSymbol;
						when: BrToggleActivatedEvent do: [ :anEvent | aBlock value: aChoice key ] ])
]
