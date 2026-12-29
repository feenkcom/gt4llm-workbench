"
I am signalled when a fact is read that its target's fact source does not have.

A misspelled or forgotten fact is an error of the planner, gate or staleness check that reads it ({{gtMethod:GtLPlanFacts>>#at:}}), never a silent nil that changes the plan. A fact of a basis that is missing when the plan is submitted is a difference that says missing ({{gtMethod:GtLPlanFacts>>#differencesFrom:}}).
"
Class {
	#name : 'GtLMissingFact',
	#superclass : 'Error',
	#category : 'Gt4Llm-Operations-Plans',
	#package : 'Gt4Llm-Operations',
	#tag : 'Plans'
}
