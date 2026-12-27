"
I hold tagged methods for the coverage examples to map; my tags are their data, not claims about the workbench.

Each method carries a `<gtLRequirement:>` pragma of one shape: {{gtMethod:GtLRequirementCoverageFixture>>#resumeExample}} names a requirement of the examples' data, {{gtMethod:GtLRequirementCoverageFixture>>#groupExample}} a group, {{gtMethod:GtLRequirementCoverageFixture>>#unknownIdExample}} an id the data lacks, and {{gtMethod:GtLRequirementCoverageFixture>>#untaggedExample}} no id at all. None is a `<gtExample>`, so a coverage that runs one records an error, which the examples use as a failing result. Only {{gtClass:GtLRequirementCoverageExamples}} uses me.
"
Class {
	#name : 'GtLRequirementCoverageFixture',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Requirements-Examples-Support',
	#package : 'Gt4Llm-Workbench-Requirements-Examples',
	#tag : 'Support'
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
