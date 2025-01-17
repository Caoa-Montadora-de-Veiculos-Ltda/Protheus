#INCLUDE "PROTHEUS.CH"
#INCLUDE 'XMLXFUN.CH'
#INCLUDE "FWADAPTEREAI.CH"
#INCLUDE "TBICONN.CH"

/*---------------------------------------------------------------------------------------
{Protheus.doc} ZGENJ002
JOB para deletar fisicamente os registros das tabelas de Saldos Contabeis
@param      _aParam
@author     Cintia Araujo
@single		10/01/2025
@history    
/*/

User Function ZGENJ002(_aParam)  // {"01","2010022001"}  {"02","2020012001"}  

    Local   _n1     := 0
    Local   _nPos   := 1
    Local   aTabs   := {'CTC','CQ0','CQ1','CQ2','CQ3','CQ4','CQ5','CQ6','CQ7','CQ8','CQ9'}
    Local   _lRet   := .T.
    Private _lJob   := IsBlind() .OR. Type("__LocalDriver") == "U"

    ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZGENJ002] Inicio do processamento. ")

    If ValType(_aParam) == "A"
        _cEmpresa 	:=  _aParam[1]
        _cFilial 	:=  _aParam[2]
    Else
        _cEmpresa	:=	"01"
        _cFilial	:=  "2010022001"
    EndIf
    
    If _lJob  //Rodando via job.
        RpcSetType(3)
        RpcSetEnv(_cEmpresa,_cFilial)

        ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZGENJ002] Abertura da empresa. Empresa: " + cEmpAnt + " | Filial: " + cFilAnt)
    
	    If !LockByName("ZGENJ002",.T.,.T.)  
            _lRet := .F.
            For _nPos := 1 To 10
                Sleep( 1000 )
                If LockByName("ZGENJ002",.T.,.T.)
                    _lRet := .T.
                EndIf
            Next		
		    If !_lRet
			    ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZGENJ002] Já existe um processamento em execução, aguarde!")
			EndIf
            
		EndIf
	EndIf

    If _lRet
        ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZGENJ002] Inicio do processamento.")

        For _n1 := 1 To Len(aTabs)
            cAliasTAB := aTabs[_n1] 
            cDelete   := "DELETE FROM "+RetSQLName(cAliasTAb) +" WHERE D_E_L_E_T_ = '*' "

            If TcSqlExec(cDelete) < 0
                Conout("Falha na deleção da tabela :" + cAliasTAB+ ", erro: "+TcSqlError() )
            Else
                Conout("Tabela "+cAliasTAB+", deletada com Sucesso" )
            EndIf
        Next _n1

        UnLockByName("ZGENJ002",.T.,.T.)

        ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZGENJ002] Termino do processamento.")
    EndIf
 
 Return()
