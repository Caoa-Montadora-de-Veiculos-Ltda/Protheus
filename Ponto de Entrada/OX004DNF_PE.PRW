#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} OX004DNF
Ponto de entrada DEPOIS DA GERACAO DA NOTA FISCAL
@author     Sandro Ferreira
@since      03/120/2024
@version    V.03 
@obs        Esta funcionalidade foi criada para manter a padronização do Faturamento  realizado pela função OFIXX004
			O item (VS3) tem que estar aberto neste momento
/*/

User Function OX004DNF
Begin Sequence
	if Type('nDesconto') <> 'N'
		Public nDesconto := 0
	EndIf
	//Retorno o percentual de desconto zerado acima
	If nDesconto > 0  
	   SA1->(DBGoTO(nRegistro))
 	   RecLock("SA1",.F.)
	   SA1->A1_DESC := 	nDesconto
	   SA1->(MsUnlock())
       nDesconto := 0
       nRegistro := 0
	EndIf
End Sequence 
Return .t.
