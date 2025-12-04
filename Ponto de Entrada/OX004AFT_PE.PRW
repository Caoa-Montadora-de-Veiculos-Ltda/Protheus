#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} OX004AIP
Ponto de entrada referente a gravação SC6, recebe matriz para execauto
@author     DAC - Denilso 
@since      20/09/2023
@version    V.03 
@obs        Esta funcionalidade foi criada para manter a padronização do Faturamento  realizado pela função OFIXX004
			O item (VS3) tem que estar aberto neste momento
/*/

User Function OX004AFT
Begin Sequence
    //Para os pedidos de garantia, zero o desconto, pois não deve ser considerado e depois que gera a nf eu retorno  

	_Tipo := U_zTpPed( VS1->VS1_XTPPED )  // Cintia Aruajo -  GAP369 24/03/2025

	If SA1->A1_DESC > 0 .AND.  VS1->VS1_XTPPED = _Tipo
	   nDesconto := SA1->A1_DESC
	   nRegistro := SA1->(RECNO())
	   RecLock("SA1",.F.)
	   SA1->A1_DESC := 0
       SA1->(MsUnlock())
       _Tipo := ""
	EndIf
End Sequence 
Return .t.
