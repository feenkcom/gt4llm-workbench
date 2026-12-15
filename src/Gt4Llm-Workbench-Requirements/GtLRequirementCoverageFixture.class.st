"
I hold tagged methods for the coverage examples to map: one names a requirement of the example data, one names no id, one an id the data lacks. My tags are the data of those examples, not claims about the workbench.
"
Class {
	#name : 'GtLRequirementCoverageFixture',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Requirements-Gt4Llm-Workbench-Requirements',
	#package : 'Gt4Llm-Workbench-Requirements',
	#tag : 'Gt4Llm-Workbench-Requirements'
}

{ #category : 'tagged methods' }
GtLRequirementCoverageFixture >> groupExample [
	"Tagged with a group: its result counts with the group's members. Not a <gtExample>, so running it is an error."

	<gtLRequirement: 'agent-workbench/client-6 a tag that names a group'>
	^ 'group'
]

{ #category : 'tagged methods' }
GtLRequirementCoverageFixture >> resumeExample [
	"Tagged but not a <gtExample>: only the coverage examples map it, and running it is an error."

	<gtLRequirement: 'agent-workbench/client-6.5 a resume continues the conversation'>
	^ 'resumed'
]

{ #category : 'tagged methods' }
GtLRequirementCoverageFixture >> unknownIdExample [
	<gtLRequirement: 'agent-workbench/request-99.1 an id the data file does not have'>
	^ 'unknown'
]

{ #category : 'tagged methods' }
GtLRequirementCoverageFixture >> untaggedExample [
	<gtLRequirement: 'a sentence that names no id'>
	^ 'untagged'
]
