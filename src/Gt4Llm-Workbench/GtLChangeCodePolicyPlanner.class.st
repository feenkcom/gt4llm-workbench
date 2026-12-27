"
I plan Change agent image code: a work session whose image does not run gets another code policy, the rule by which its agent image takes the workbench code at its next start.

My kind is {{gtMethod:GtLOperationKind class>>#changeCodePolicy}}. Two steps: a guard that refuses a policy Create would refuse for the image's code as the workbench image knows it ({{gtClass:GtLCheckCodePolicyAction}}), then the descriptor is written with the new policy ({{gtClass:GtLChangeCodePolicyAction}}), whose undo writes the policy it replaced back. The policy replaced is read as the fact codePolicy, so a plan shown before another change is stale. Nothing changes in the image until it starts.
"
Class {
	#name : 'GtLChangeCodePolicyPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLChangeCodePolicyPlanner class >> plansFromItsArguments [
	^ true
]

{ #category : 'planning' }
GtLChangeCodePolicyPlanner >> addStepsTo: aPlan for: aCodePolicy from: aFacts [
	| aRecord |
	aRecord := aCodePolicy ifNotNil: [ aCodePolicy asSpecDictionary ].
	(self
		add: (GtLCheckCodePolicyAction with: (Dictionary new
						at: 'codePolicy' put: aRecord;
						yourself))
		to: aPlan
		from: aFacts) role: #guard.
	self
		add: (GtLChangeCodePolicyAction from: (aFacts at: 'codePolicy') to: aRecord)
		to: aPlan
		from: aFacts.
	^ aPlan
]

{ #category : 'accessing' }
GtLChangeCodePolicyPlanner >> kindKey [
	^ #changeCodePolicy
]
