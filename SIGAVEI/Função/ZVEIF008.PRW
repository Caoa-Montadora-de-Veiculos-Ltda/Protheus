#include "totvs.ch"


/*---------------------------------------------------------------------------------------
{Protheus.doc} ZVEIF008
Valida CHASSI em campo VRK_CHASSI Rotina de Pedido de Venda Montadora
@param      cChassi
@author     Jose Reynaldo Boava Jr 
@single		12/01/2026
@version    Nao Informado
@since      Nao Informado  
@return    	.T./.F.
@sample     Nao Informado
@obs         
@project    CAOA - SIGAVEI
@menu       Nao Informado
/*/


User Function ZVEIF008(cChassi)

	cChassi := alltrim(cChassi)

//	MsgAlert('Mostrar o CHASSI. Atenção!')

	cSQL := "SELECT COUNT(*) " +;
				" FROM " + RetSQLName("SBF") + " SBF " +;
			" WHERE SBF.BF_FILIAL = '" + FWxFilial("SBF") + "'" +;
				" AND SBF.BF_NUMSERI = '" + cChassi + "'" +;
				" AND SBF.BF_QUANT > 0" +;
				" AND SBF.D_E_L_E_T_ = ' '"
	
	If FM_SQL(cSQL) <= 0 .and. !Empty(cChassi)
		MsgAlert('Veículo sem saldo no estoque por endereço/número de série. Verifique em Saldo por endereço. Atenção!!!')
	//	FMX_HELP("VA060ERR009","Veículo sem saldo no estoque por endereço/número de série.","Verifique se o chassi está com saldo na tabela de Saldos por Endereço(SBF).")
		Return .f.
	EndIf
Return .t.
