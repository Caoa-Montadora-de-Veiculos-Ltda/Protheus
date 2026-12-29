#include "totvs.ch"
#include "TOPCONN.CH"
#Include "TbiConn.ch"

/*/{Protheus.doc} JobProc1
            Execução da função FSJbPrc1 [Schedule/menu]
            Integração de Cliente Dealernet
            Gravação da Tabela Muro ZZV x SA1 [executada síncrona WS_Dealernet método CriaCliente]
@type       User Function
@author     TOTVS
@since      12/02/2026
@version    12.1.2410
/*/
User Function JobProc1( aParam as array )
    Local cMsRet    as character

    Default aParam  := {}

    cMsRet          := ""

    if Len(aParam) > 0  //Schedule 

        cEmp        := aParam[1]
        cFil        := aParam[2]
        cUserLoc    := GetSrvProfString( "FS_RPCUSER"       ,"" )
        cSenhLoc    := GetSrvProfString( "FS_RPCPASSWORD"   ,"" )

        StartJob("U_ProcCli",GetEnvServer(),.T.,cEmp,cFil,cUserLoc,cSenhLoc)

    Else //Chamada sincrona dentro do fonte WS_Dealernet.prw
        U_FSJbPrc1(@cMsRet)
    Endif
    
Return(Nil)
/*/{Protheus.doc} U_FSJbPrc1
Executa a inclusão do registro.
@type staticfunction
@author TOTVS
@since 25/03/2024
@version 12.1.2410
@history 29/10/2026;Wanderley M Silva;Chamado 000920 - iinclusao dos grupos de clientes ZCRi e ZCRC com regra especifica
/*/
User Function FSJbPrc1( cMsRet as character )
    Local aDados            as Array
    Local cTipo             as Character
    Local cCGC              as Character
    Local aErro             as Array
    Local cErro             as Character
    Local nX                as Numeric
    Local cCodLoj           as Character
    Local cNomFant          as Character
    Local cDDD              as Character
    Local cTel              as Character
    Local cPessoa           as Character
    Local cCodMun           as Character
    Local cContrib          as Character
    Local cPais             as Character
    Local cCodPais          as Character
    Local aPais             as Array
    Local cAliasSA1         as character
    Local cCodSA1           as character
    Local nOpc              as numeric
    Local cRegEstr          as character
    Local cWSDLN01          as characater


    Private lMsErroAuto     := .F.      //Define que o help deve ser gravado no arquivo de log 
    Private lMsHelpAuto	    := .T.      //Força a gravação das informações de erro em array para manipulação da gravação
    Private lAutoErrNoFile  := .T.      //Essa variável controle que o Log deve ser armazenado em memória e não em um arquivo

    Default cMsRet          := ""

    aErro                   := {}
    cErro                   := ""
    nX                      := 0
    cCodLoj                 := "01"
    cTipo                   := "F"
    cPessoa                 := ""
    cCGC                    := ""
    cNomFant                := AllTrim(ZZV->ZZV_NOM1)
    cNomFant                := SubStr(cNomFant, 1, At(" ", cNomFant) - 1)   // Nome fantasia será o primeiro nome da Razão Social.
    cDDD                    := SubStr(ZZV->ZZV_TEL1, 1, 2)                  // Dois primeiros caracteres serão o DDD.
    cTel                    := SubStr(ZZV->ZZV_TEL1, 4)                     // Do quarto caractere adiante será o número do telefone.
    cCodMun                 := ""
    cContrib                := "2"
    aPais                   := SiglaPais( Alltrim( ZZV->ZZV_PAIS ) )
    cPais                   := aPais[1]
    cCodPais                := aPais[2]
    cAliasSA1               := GetNextAlias()
    nOpc                    := 3
    aRetLoja                := {}
    cRegEstr                := ""
    cContato                := ""
    cWSDLN01                 := AllTrim(SuperGetMV("FS_WSDLN01",,"006"))

    if Alltrim( ZZV->ZZV_GRCTCL ) == "ZCEX" //Cliente Estrangeiro

        cTipo       := "X"   
        cCodMun     := "99999"
        cEst        := "EX"
        cPessoa     := " "
        cCGC        := Replicate( "0"   ,GetSX3Cache( "A1_CGC"  ,"X3_TAMANHO") )
        cRegEstr    := ZZV->ZZV_ESTRAN 

        If Empty(cPais) .or. Alltrim(ZZV->ZZV_PAIS) == "BR" .or. Alltrim(ZZV->ZZV_PAIS) == "BRA"

            aPais       := SiglaPais( Alltrim( SuperGetMV("FS_DLRNETR"  ,.F.    ,"DVS") ) )
            cPais       := aPais[1]
            cCodPais    := aPais[2]

        Endif

        cContaCTB       := SuperGetMV("FS_DLRNET1"  ,.F.    ,"1120101012")    //Estrangeiro

    Else

        if Empty( ZZV->ZZV_CODMUN )
            
            CC2->(DBSetOrder(4)) // Indice 4 - CC2_FILIAL+CC2_EST+CC2_MUN
            If CC2->(DBSeek(FWxFilial("CC2")+PadR(ZZV->ZZV_REGIAO, 2)+ZZV->ZZV_CIDADE))
                cCodMun := CC2->CC2_CODMUN
            EndIf

        Else
            cCodMun := ZZV->ZZV_CODMUN
        Endif

        cEst    := AllTrim(ZZV->ZZV_REGIAO)

        If !Empty(ZZV->ZZV_CNPJ)
            cPessoa             := "J"
            cCGC                := AllTrim(ZZV->ZZV_CNPJ)

            aSM0 := FWLoadSM0()
		    If aScan(aSM0,{ |x| x[18] == AllTrim(cCGC) } ) > 0            
                cContaCTB       := SuperGetMV("FS_DLRNET2"  ,.F.    ,"1120101008")    //Intercompany                 
            Else
                cContaCTB       := SuperGetMV("FS_DLRNET3"  ,.F.    ,"1120101001")    //Cliente
            Endif

        ElseIf !Empty(ZZV->ZZV_CPF)
            cPessoa             := "F"
            cCGC                := AllTrim(ZZV->ZZV_CPF)
            cContaCTB           := SuperGetMV("FS_DLRNET3"  ,.F.    ,"1120101001")    //Cliente
        Endif

    Endif
    
    if cTipo == "X" //Se Cliente Estrangeiro (controle pelo RG Estrangeiro A1_PFISICA)

        BeginSql Alias cAliasSA1

            SELECT 	SA1.R_E_C_N_O_ AS RECSA1
            FROM 	%table:SA1% SA1
            WHERE 	A1_PFISICA = %exp:cRegEstr%            
                AND SA1.%notdel%

        EndSQL

    Else       

        BeginSql Alias cAliasSA1

            SELECT 	SA1.R_E_C_N_O_ AS RECSA1
            FROM 	%table:SA1% SA1
            WHERE 	A1_CGC      = %exp:cCGC%
                AND SA1.%notdel%           

        EndSQL

    Endif

    //ACSJ 27/03/2026
    //Inclusão não enviar Codigo/Loja
    //Controle de Loja por Raiz de CNPJ é realizado por ponto de entrada CRMA980_PE

    If (cAliasSA1)->( !EoF() )       

        nOpc    := 4
     
        SA1->( dbGoTo( (cAliasSA1)->RECSA1 ) )
        
        cCodSA1 := SA1->A1_COD
        cLojSA1 := SA1->A1_LOJA     

    Endif

    cContato := Substr(AllTrim(ZZV->ZZV_NOME) + Space(1) + AllTrim(ZZV->ZZV_SOBRNO), 1, TamSX3("A1_CONTATO")[1])

    (cAliasSA1)->( dbCloseArea() )

    cContrib := ContribICMS(Caractere(ZZV->ZZV_INSCRE), cPessoa)

    aDados :=   {	{ "A1_PESSOA"   ,cPessoa                                                        ,Nil }  ,;                    
                    { "A1_NOME"	    ,AllTrim(ZZV->ZZV_NOM1)                                         ,Nil }  ,;
                    { "A1_NREDUZ"   ,cNomFant                                                       ,Nil }  ,;
                    { "A1_TIPO"	    ,cTipo                                                          ,Nil }  ,;
                    { "A1_DDD"	    ,cDDD                                                           ,Nil }  ,;
                    { "A1_TEL"	    ,cTel                                                           ,Nil }  ,;
                    { "A1_PAIS"	    ,cPais                                                          ,Nil }  ,;
                    { "A1_CONTATO"  ,AllTrim(cContato)                                              ,Nil }  ,;
                    { "A1_END"	    ,AllTrim(ZZV->ZZV_END) + ", " + AllTrim(ZZV->ZZV_NUMERO)        ,Nil }  ,;
                    { "A1_BAIRRO"   ,AllTrim(ZZV->ZZV_BAIRRO)                                       ,Nil }  ,;
                    { "A1_EST"	    ,cEst                                                           ,Nil }  ,;
                    { "A1_COD_MUN"  ,AllTrim(cCodMun)                                               ,Nil }  ,;
                    { "A1_MUN"	    ,AllTrim(ZZV->ZZV_CIDADE)                                       ,Nil }  ,;
                    { "A1_CEP"	    ,Alltrim(ZZV->ZZV_CODPOS)                                       ,Nil }  ,;
                    { "A1_EMAIL"	,AllTrim(ZZV->ZZV_EMAIL)                                        ,Nil }  ,;
                    { "A1_INSCR"	,AllTrim(Caractere(ZZV->ZZV_INSCRE))                            ,Nil }  ,;
                    { "A1_INSCRM"   ,AllTrim(Caractere(ZZV->ZZV_INSCRM))                            ,Nil }  ,;
                    { "A1_COMPLEM"  ,AllTrim(ZZV->ZZV_COMPL)                                        ,Nil }  ,;
                    { "A1_CONTRIB"  ,cContrib                                                       ,Nil }  ,;
                    { "A1_CODPAIS"  ,cCodPais                                                       ,Nil }  ,;
                    { "A1_CODSEG"   ,iif(Alltrim( ZZV->ZZV_GRCTCL) $ "ZCRI|ZCRC",cWSDLN01,ZZV->ZZV_GRPCLI) ,Nil }  ,; //cHAMADO 000920
                    { "A1_SUFRAMA"  ,AllTrim(Caractere(ZZV->ZZV_SUFRAM))                            ,Nil }  ,;
                    { "A1_PFISICA"  ,cRegEstr                                                       ,Nil }  ,;
                    { "A1_IDZZV"    ,ZZV->ZZV_ID                                                    ,Nil }  ,;  
                    { "A1_XINTEG"   ,"S"                                                            ,Nil }  ,;       
                    { "A1_CONTA"    ,cContaCTB                                                      ,Nil }   ;                          
                }

    if nOpc == 3

        aAdd( aDados    ,{ "A1_CGC"	    ,Caractere(cCGC)                                            ,Nil } )

    Else
        
        aAdd( aDados    ,{ "A1_COD"	    ,cCodSA1                                                    ,Nil } )
        aAdd( aDados    ,{ "A1_LOJA"    ,cLojSA1                                                    ,Nil } )  

    Endif

    MSExecAuto( { |x, y| CRMA980( x, y ) }, aDados, nOpc ) //nOpc (3-Inclusão, 4-Alteração, 5-Exclusão)
    
    If lMsErroAuto
        
        aErro := GetAutoGRLog()
        cErro := ""

        For nX := 1 To Len(aErro)
            cErro += aErro[nX] + CRLF
        Next nX

        RecLock("ZZV", .F.)
            ZZV->ZZV_STATUS := "E" // Importado com erro.
            ZZV->ZZV_MOTIMP := cErro
        ZZV->(MSUnlock())
        
        cCodSA1 := ""
        cMsRet  += iif(nOpc == 3," - [INCLUSAO]"," - [ALTERACAO]")    + cErro

    Else

        ConfirmSX8()
        
        RecLock("ZZV", .F.)
            ZZV->ZZV_STATUS := "I" // Importado com sucesso.
            ZZV->ZZV_A1COD  := SA1->A1_COD
            ZZV->ZZV_A1LOJ  := SA1->A1_LOJA
        ZZV->(MSUnlock())

        cCodSA1 := SA1->A1_COD + SA1->A1_LOJA
        cMsRet	+=  "Cliente recebido e processado com sucesso - " + iif(nOpc == 3,"[INCLUSAO]","[ALTERACAO]") + CRLF +;
                    "Código/Loja " + SA1->A1_COD + "/" + SA1->A1_LOJA

    EndIf

    If !IsBlind()
        msgalert(cMsRet)
    Endif
    
Return(cCodSA1)
/*/{Protheus.doc} Caractere
Retira caracteres especiais de uma string.
@type staticfunction
@author TOTVS
@since 25/03/2024
@version 12.1.2410
@param cTexto, character, texto a ser tratado
@return character, string tratada
/*/
Static Function Caractere(cTexto)

    Local aRetirar As Array
    Local nC As Numeric

    aRetirar := {"-", ".", "/"}
    nC       := 0

    For nC := 1 To Len(aRetirar)
        cTexto := StrTran(cTexto, aRetirar[nC], "")
    Next nC

Return(cTexto)
/*/{Protheus.doc} SiglaPais
Busca o código do país de acordo com a sigla.
@type staticfunction
@author TOTVS
@since 28/03/2024
@version 12.1.2410
@param cSigla, character, sigla do país
@return character, código do país
/*/
Static Function SiglaPais(cSigla)
    Local cQuery    as character
    Local oQry      as Object
    Local nParam    as numeric
    Local cAliasQry as character
    Local aRet      as array
    Local nCont     as numeric
    Local n_X       as numeric
    Local lBrasil   as logical
    
    cAliasQry       := GetNextAlias()
    aRet            := {"", ""}
    nCont           := 1
    lBrasil         := .f.

    if cSigla == "BR" .or. cSigla == "BRA"
        nCont   := 2        
        lBrasil := .t.
    Endif

    For n_X := 1 to nCont
        
        nParam      := 1

        if lBrasil

            if n_X  == 1
                cSigla := "BR"
            Else
                cSigla := "BRA"
            Endif

        Endif

        cQuery      := "SELECT YA_CODGI, YA_SISEXP "
        cQuery      += "FROM " + RetSQLName("SYA") + " SYA "
        cQuery      += "WHERE SYA.YA_FILIAL = ? "
        cQuery      += "AND SYA.YA_SIGLA = ? "
        cQuery      += "AND SYA.D_E_L_E_T_ = ' ' "

        cQuery      := ChangeQuery(cQuery)
        oQry        := FWPreparedStatement():New(cQuery)

        oQry:SetString(nParam++, FWxFilial("SYA"))
        oQry:SetString(nParam++, cSigla)

        cAliasQry   := MPSYSOpenQuery(oQry:GetFixQuery(), cAliasQry)

        If (cAliasQry)->( !EoF() )

            aRet    := {(cAliasQry)->YA_CODGI, StrZero(Val((cAliasQry)->YA_SISEXP), TamSX3("A1_CODPAIS")[1])}

            (cAliasQry)->(DBCloseArea()) 
            Exit

        Else

            (cAliasQry)->(DBCloseArea())
            
        EndIf

    Next

    FwFreeObj(oQry)

Return(aRet)

/*/{Protheus.doc} ProcCli
    
    Prepara ambiente na chamada via schedule para importar clientes 
    pendentes na tabela muro ZZV

@type staticfunction
@author TOTVS
@since 24/07/2026
/*/

User Function ProcCli(cEmp,cFil,cUserLoc,cSenhLoc)

    Local cAliasZZV as character
    Local cMsRet    as character

    //Abre empresa  
    if Type("cFilAnt") == "C" .and. Type("cEmpAnt") == "C" .and. Type("dDataBase") == "D" .and. TCIsConnected()
        Conout( FWTimeStamp(2) + "JobProc1 - Ambiente já aberto com conexão no banco de dados" )
    else
        PREPARE ENVIRONMENT EMPRESA cEmp FILIAL cFil MODULO "FIN" TABLES "ZZV"
        Conout( FWTimeStamp(2) + "JobProc1 - Iniciou o ambiente: Empresa: "+cEmp+" Filial: "+cFil)
    endif
    
    cAliasZZV   := GetNextAlias()

    BeginSql Alias cAliasZZV

        SELECT ZZV.ZZV_STATUS
        FROM %table:ZZV% ZZV

        WHERE ZZV.ZZV_STATUS = 0 //Cliente Pendente de importação
        AND ZZV.%notdel%

    EndSQL

    While (cAliasZZV)->(!EoF())

        U_FSJbPrc1(@cMsRet)

        Conout( FWTimeStamp(2) + "JobProc1 - "+cMsRet )

        (cAliasZZV)->(DbSkip())
    EndDo
        
Return Nil
/*/{Protheus.doc} ContribICMS
Define o contribuinte ICMS a partir da inscricao estadual e do tipo de pessoa.
Pessoa fisica permanece nao contribuinte. IE preenchida e diferente de isento indica contribuinte.

@type staticfunction
@author Pedro Oliveira
@since 14/10/2026
@version 12.1.2410
@param cInscr, character, Inscricao estadual
@param cTipoPes, character, Tipo de pessoa (F = fisica)
@return character, 1 = Sim ou 2 = Nao
/*/
Static Function ContribICMS(cInscr, cTipoPes)
    Local cContrib  as Character
    Local cIE       as Character

    cContrib    := "2"
    cIE         := Upper(AllTrim(cInscr))

    If !(cTipoPes == "F") .And. !Empty(cIE) .And. !("ISENT" $ cIE)
        cContrib := "1"
    EndIf

Return cContrib
