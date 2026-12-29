"
I am where a target's facts come from, read only.

A subclass answers {{gtMethod:GtLFactSource>>#factAt:ifAbsent:}}, from what is known already (a monitor's last probe, a status file) rather than by probing, so that making a plan stays cheap and changes nothing. {{gtMethod:GtLFactSource>>#facts}} gives a fresh {{gtClass:GtLPlanFacts}} on me for each plan. {{gtClass:GtLBlockFactSource}} is a source of named blocks.
"
Class {
	#name : 'GtLFactSource',
	#superclass : 'Object',
	#category : 'Gt4Llm-Operations-Plans',
	#package : 'Gt4Llm-Operations',
	#tag : 'Plans'
}

{ #category : 'reading' }
GtLFactSource >> factAt: aKey ifAbsent: aBlock [
	^ self subclassResponsibility
]

{ #category : 'reading' }
GtLFactSource >> facts [
	^ GtLPlanFacts on: self
]
