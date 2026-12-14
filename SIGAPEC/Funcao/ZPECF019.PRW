#Include 'Protheus.ch'
#Include 'TopConn.ch'
#include "rwmake.ch"
#include "TOTVS.ch"
/*/{Protheus.doc} ZPECF019
@param  	
@author 	CAOA - A.Carlos
@version  	P12.1.23
@since  	11/05/2022
@return  	NIL
@obs        Chamado pelo PE VFATECLI 
@project
@history    Mostrar saldo de crédito do cliente FP.   
/*/	
User Function ZPECF019()
Local _nSaldo       := 0                    As Numeric
Local _cCodcli      := SA1->A1_COD          As Character
Local _cMsg         := ""                   As CharacTer     
Local _cStatus                              As CharacTer    
Local _oCalculoLC						    As Object 
Local _oSaldoLC							    As Object

//Private cCodcli     := SA1->A1_COD
//Private cTipoCred   := SA1->A1_XTPCRED

    //GAP758 - Melhoria Limite de Credito a vista  DAC 17/11/2026
    //Atualizado para executar o calculo para nova funcionalidade de calculo limite de credito
    //IF SA1->A1_XLC > 0 
    //_aRetLc := U_ZFATF014(cCodcli,cTipoCred) //Verifica saldo usado
    //GAP758 - Melhoria Limite de Credito a vista
    //ZFATF014(_cCliFat, _cTpCred, _cLoja, _lZera, _cStatusFil, _lViewLog)
    _oCalculoLC := U_ZFATF014( _cCodcli, /*_cTpCred*/, /*_cLoja*/, /*_lZera*/, /*_cStatusFil*/, /*_lViewLog*/ ) //Verifica saldo usado, não mandar o tipo para que localize
    _oSaldoLC   := _oCalculoLC:GetJsonObject("grava")
    _cStatus    := _oSaldoLC["a1_xstafp"]   //SA1->A1_XSTAFP
    _nSaldo     := _oSaldoLC["a1_xfpsal"]   //SA1->A1_XFPSAL
	//1=Credito Disponivel;2=Falta de Saldo;3=Titulos Em Atraso;4=Credito Vencido;5=Bloqueado                                         
	//If _aRetLc[01] == "2"
    If _cStatus == "2"
		_cMsg := "Cliente não possui limite de crédito disponível Status [2]"  + chr(13) + chr(10)
	ElseIf _cStatus == "3"
		_cMsg := "Cliente possui algum titulo com mais de 3 dias em atraso Status[3]" + chr(13) + chr(10)
	ElseIf _cStatus == "4"
		_cMsg := "Cliente possui limite de crédito vencido Status[4]" + chr(13) + chr(10)
	ElseIf _cStatus == "5"
		_cMsg :=  "Cliente possui limite de crédito bloqueado Status[5]" + chr(13) + chr(10)
	EndIf
    //_nSaldo := SA1->A1_XFPSAL
    If _nSaldo > 0
        MsgInfo(_cMsg + "Cliente possui Saldo disponível: R$ " + Alltrim(Transform(nSaldo,"@E 999,999,999.99")) , "Atenção!")
    ENDIF
    //ENDIF
    /*IF SA1->A1_LC > 0
        nLCDis := U_ZPECF020(cCodcli)
        MsgInfo("Cliente possui Saldo LC disponível: R$ " + Alltrim(Transform(nLCDis,"@E 999,999,999.99")) , "Atenção!")
    ENDIF*/ 

Return Nil 
