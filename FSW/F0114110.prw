#Include "TOTVS.CH"
#include "COLORS.CH"

#Define cSEPARA ";"

/*/{Protheus.doc} F0114110          
            Ajustes de Saldos de Poder de Terceiros            
            Importação de Notas de Saída via XML e Ajuste de Saldo SB6 via CSV            
@author     Alexandre Caetano | Finalização - Denis Rodrigues 15/06/2026
@since      14/05/2026
@version    12.1.2410
@param      
@return
@history
/*/
User Function F0114110()

    Local aButtons          as array
    Local aSays             as array
    Local aParParamBox      as array
    Local aArqXML           as array
    Local cTESEnt           as character
    Local cCondPag          as character  
    Local cMsgRet           as character
    Local cRealName         as character
    Local cMsgStSX6         as character 
    Local cMask             as character
    Local cFile             as character
    Local cProcXML          as character   
    Local cLogsXML          as character
    Local nOpca             as numeric
    Local nTipo             as numeric
    Local nUltRg            as numeric  
    Local lExecOK           as logical
    Local oFont             as object
    Local oDlgFim           as object

    Private cSussXML        as character
    Private cFalhXML        as character
    Private aRetParamBox    as array    //Deve ser Private
    
    aRetParamBox            := {}       //Deve ser Private
    aButtons                := {}
    aSays                   := {}
    aArqXML                 := {}
    nOpca                   := 1    
    cCadastro               := "F0114110"
    cMsgRet                 := ""
    cRealName               := ""
    cMask                   := "Arquivos Texto" + "(*.TXT)|*.txt|"
    cFile                   := ""
       
    //Inclusão de informações para tela de processamento
    lExecOK := VerStSX6( @cMsgStSX6 )

    aAdd( aSays  ," Este programa realiza a atualização de Saldo de Poder Terceiro "            ) 
    aAdd( aSays  ,"  "                                                                          )
    aAdd( aSays  ,cMsgStSX6                                                                     )
    aAdd( aSays  ,"  "                                                                          )
    aAdd( aSays  ,'<b>' + " Sempre verIfique os parâmetros antes da execução da rotina" + '</b>')
    aAdd( aSays  ," "                                                                           )
    aAdd( aSays  ," Confirma execução desta rotina?"                                            )

	aAdd( aButtons  ,{1 ,.T.    ,{ |o|  o:oWnd:End()     ;
                                 }                              ;
                     }                                          ;  
        )

    aAdd( aButtons  ,{5 ,.T.    ,{ |o|  ShowSX6()        ;
                                 }                              ;
                     }                                          ;  
        )

	aAdd( aButtons  ,{2 ,.T.    ,{ |o|  nOpca:= 0       ,;
                                        o:oWnd:End()	 ;
                                 }                              ;
                     }                                          ;
        )

    //Atualiza Variáveis de setup SX6
    If nOpca == 1 

        cTESEnt  := PadR( Alltrim( SuperGetMV( "FS_GP14101" ,.F.,"" ) )  ,GetSX3Cache( "F4_CODIGO","X3_TAMANHO" ) )
        cProcXML := Alltrim( SuperGetMV( "FS_GP14102" ,.F.,"" ) )
        cSussXML := Alltrim( SuperGetMV( "FS_GP14103" ,.F.,"" ) )
        cFalhXML := Alltrim( SuperGetMV( "FS_GP14104" ,.F.,"" ) )
        cLogsXML := Alltrim( SuperGetMV( "FS_GP14105" ,.F.,"" ) )
        cCondPag := PadR( Alltrim( SuperGetMV( "FS_GP14106" ,.F.,"" ) )  ,GetSX3Cache( "E4_CODIGO","X3_TAMANHO" ) )

    EndIf  

    //---
    Do While nOpca == 1  

        cMsgRet := ""       

        FormBatch( "Atualização de Saldo de Poder Terceiros",aSays,aButtons )

        If nOpca == 1 .AND. lExecOK

            aParParamBox := {}

            aAdd( aParParamBox 	,{  6                                  ,;  // Tipo 6 -> File
                                    "Pasta Arquivos XML "              ,;  // [2]-Descricao
                                    cProcXML                           ,;  // [3]-String contendo o inicializador do campo
                                    ""                                 ,;  // [4]-String contendo a Picture do campo
                                    ".T."                              ,;  // [5]-String contendo a Valid
                                    ".T."                              ,;  // [6]-String contendo a validacao When
                                    090                                ,;  // [7]-Tamanho do MsGet
                                    .F.                                ,;  // [8]-Flag .T./.F. Parametro Obrigatorio ?
                                    ""                                 ,;  // [9]-Texto contendo os tipos de arquivo, exemplo: "Arquivos .CSV |*.CSV"
                                    ""                                 ,;  // [10]-Diretorio inicial do cGetFile
                                    GETF_LOCALHARD + GETF_RETDIRECTORY ,;  // [11]-Número relativo a visualização, podendo ser por diretório ou por arquivo (0,1,2,4,8,16,32,64,128)
                                }                                      ;
                )

            aAdd( aParParamBox 	,{  6                                  ,;  // Tipo 6 -> File
                                    "Arquivo CSV de Ajuste "           ,;  // [2]-Descricao
                                    ""                                 ,;  // [3]-String contendo o inicializador do campo
                                    ""                                 ,;  // [4]-String contendo a Picture do campo
                                    ".T."                              ,;  // [5]-String contendo a Valid
                                    ".T."                              ,;  // [6]-String contendo a validacao When
                                    090                                ,;  // [7]-Tamanho do MsGet
                                    .F.                                ,;  // [8]-Flag .T./.F. Parametro Obrigatorio ?
                                    "Arquivos .CSV |*.CSV"             ,;  // [9]-Texto contendo os tipos de arquivo, exemplo: "Arquivos .CSV |*.CSV"
                                    ""                                 ,;  // [10]-Diretorio inicial do cGetFile
                                    GETF_LOCALHARD                     ,;  // [11]-Número relativo a visualização, podendo ser por diretório ou por arquivo (0,1,2,4,8,16,32,64,128)
                                }                                      ;
                )

            If ParamBox(	aParParamBox						                        ,;  //01 - < aParametros > - Vetor com as configurações
                            "Preparação do Processamento"		                        ,;  //02 - < cTitle >      - Título da janela
                            aRetParamBox						                        ,;  //03 - < aRet >        - Vetor passador por referencia que contém o retorno dos parâmetros
                            {||VldParamB(cTESEnt,@aArqXML,@nTipo,@nUltRg,cCondPag ) }   ,;  //04 - < bOk >         - Code block para validar o botão Ok
                                                                                        ,;  //05 - < aButtons >    - Vetor com mais botões além dos botões de Ok e Cancel
                            .t.									                        ,;  //06 - < lCentered >   - Centralizar a janela
                                                                                        ,;  //07 - < nPosX >       - Se não centralizar janela coordenada X para início
                                                                                        ,;  //08 - < nPosY >       - Se não centralizar janela coordenada Y para início
                                                                                        ,;  //09 - < oDlgWizard >  - Utiliza o objeto da janela ativa
                                                                                        ,;  //10 - < cLoad >       - Nome do perfil se caso for carregar
                            .f.									                        ,;  //11 - < lCanSave >    - Salvar os dados informados nos parâmetros por perfil
                            .f.	 								                         ;  //12 - < lUserSave >   - Configuração por usuário
                        )

                FWMsgRun( NIL,{|oSay| fExecuta( oSay,;
                                                nTipo,;
                                                aRetParamBox[1],;
                                                aArqXML,;
                                                aRetParamBox[2],;
                                                cTESEnt,;
                                                nUltRg,;
                                                @cMsgRet,;
                                                cCondPag ) },"Aguarde!","Processando dados" ) 

                //Gravação do LOG na pasta informada no parâmetro SX6
                cFile   := cLogsXML + DtoS( date() ) + "_" + StrTran( time(),":","" ) + "_F0114110_ Saldo de Poder em Terceiro.txt"
                MemoWrite( cFile, cMsgRet )

                cFile   := ""
                //--------------
                
                DEFINE Font oFont Name "Mono AS" Size 5, 12

                DEFINE MSDIALOG oDlgFim Title "Atualização concluida." From 3, 0 to 440, 620 Pixel

                @ 5, 5 Get oMemo Var cMsgRet Memo WHEN .F. Size 300, 190 Of oDlgFim Pixel
                oMemo:bRClicked := { || AllwaysTrue() }
                oMemo:oFont     := oFont

                DEFINE SButton From 200, 175 Type  2 Action oDlgFim:End() Enable Of oDlgFim Pixel 
                DEFINE SButton From 200, 145 Type 13 Action ( cFile := cGetFile( cMask, "" ), If( cFile == "", .T., ;
                MemoWrite( cFile, cMsgRet ) ) ) Enable Of oDlgFim Pixel

                ACTIVATE MSDIALOG oDlgFim CENTER
                    
            EndIf  

        EndIf  

    EndDo

Return(Nil)

/*/{Protheus.doc} VerStSX6          
            Ajustes de Saldos de Poder de Terceiros            
            VerIfica Status dos Parâmetros na SX6 e so permite execução quando existentes
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      cMsgStSX6   ,character  ,mensagem de execução da rotina [Referência @]
@return     lRet        ,logical    ,.T. Parâmetros cadastrados
                                     .F. Falha na verIficação dos parâmetros
@history
/*/
Static Function VerStSX6( cMsgStSX6 as character )

    Local lRet as logical
    
    lRet := .T.

    If  (   GetMV( "FS_GP14101",.T. ) .And. ;
            GetMV( "FS_GP14102",.T. ) .And. ;
            GetMV( "FS_GP14103",.T. ) .And. ; 
            GetMV( "FS_GP14104",.T. ) .And. ;
            GetMV( "FS_GP14105",.T. ) .And. ;
            GetMV( "FS_GP14106",.T. ) )
    
        If Empty( GetMV( "FS_GP14101",.F. ) ) .or. ;
           Empty( GetMV( "FS_GP14102",.F. ) ) .or. ;
           Empty( GetMV( "FS_GP14103",.F. ) ) .or. ;
           Empty( GetMV( "FS_GP14104",.F. ) ) .or. ;
           Empty( GetMV( "FS_GP14105",.F. ) ) .or. ;
           Empty( GetMV( "FS_GP14106",.F. ) )
        
            lRet := .F.
            cMsgStSX6 := '<span style="font-size: 13px; color: red;"><b>VerIficação SX6 = FALHA [Rotina não pode ser executada]<b></span>'

        Else
            cMsgStSX6 := '<span style="font-size: 13px; color: green;"><b>VerIficação SX6 = SUCESSO [Rotina apta para execução]</b></span>'
        EndIf  

    Else

        lRet := .F.
        cMsgStSX6 := '<span style="font-size: 13px; color: red;"><b>VerIficação SX6 = FALHA [Rotina não pode ser executada]<b></span>'
    
    EndIf  

Return(lRet)

/*/{Protheus.doc} VerStSX6          
            Ajustes de Saldos de Poder de Terceiros            
            Exibe tela com status/conteúdo dos parâmetros envolvidos na rotina
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      
@return     
@history
/*/
Static Function ShowSX6()

    Local aSize         as array     
    Local cTitMnt       as character
    Local cFS011401A    as character
    Local cFS011402A    as character
    Local cFS011403A    as character
    Local cFS011404A    as character
    Local cFS011405A    as character
    Local cFS011406A    as character
    Local cFS011401B    as character
    Local cFS011402B    as character
    Local cFS011403B    as character
    Local cFS011404B    as character
    Local cFS011405B    as character
    Local cFS011406B    as character
    Local cTxtVerm      as character
    Local cTxtVerd      as character
    Local cTxtFim       as character
    Local cNLocaliz     as character
    Local lFS011401     as logical
    Local lFS011402     as logical
    Local lFS011403     as logical
    Local lFS011404     as logical
    Local lFS011405     as logical
    Local lFS011406     as logical 
    Local oBtn          as object
    Local oDlgMnt       as object
    Local oFWLayer      as object        
    Local oPan1         as object
    Local oPan2         as object
    Local oPan3         as object
    Local oPan4         as object
    Local oPan5         as object
    Local oPan6         as object

    aSize               := MsAdvSize()
    cTitMnt             := "Status dos Parâmetros"
    cFS011401A          := "FS_GP14101 - Determina a TES utilizada na geração da movimentação fiscal (MATA920)."
    cFS011402A          := "FS_GP14102 - Pasta padrão de Origem dos arquivos XML."
    cFS011403A          := "FS_GP14103 - Pasta onde devem ser movidos arquivos XMLs executados com sucesso."
    cFS011404A          := "FS_GP14104 - Pasta onde devem ser movidos arquivos XMLs executados com falha."
    cFS011405A          := "FS_GP14105 - Pasta onde devem ser gravados os arquivos de LOGs."
    cFS011406A          := "FS_GP14106 - Condição de Pagamento padrão para a geração da Nota Fiscal."
    lFS011401           := GetMV( "FS_GP14101",.T. )
    lFS011402           := GetMV( "FS_GP14102",.T. )
    lFS011403           := GetMV( "FS_GP14103",.T. )
    lFS011404           := GetMV( "FS_GP14104",.T. )
    lFS011405           := GetMV( "FS_GP14105",.T. )
    lFS011406           := GetMV( "FS_GP14106",.T. )
    cTxtVerm            := '<span style="font-size: 13px; color: red;"><b>'
    cTxtVerd            := '<span style="font-size: 13px; color: green;"><b>'
    cTxtFim             :='</span></b>'
    cNLocaliz           := cTxtVerm+"PARÂMETRO NÃO LOCALIZADO"+cTxtFim

    If lFS011401
        cFS011401B := "Conteúdo Atual: " + cTxtVerd + SuperGetMV("FS_GP14101"  ,.F. ,""  ) + cTxtFim
    Else       
        cFS011401B := cNLocaliz
    EndIf  

    If lFS011402
        cFS011402B := "Conteúdo Atual: " + cTxtVerd + SuperGetMV("FS_GP14102"  ,.F. ,""  ) + cTxtFim
    Else       
        cFS011402B := cNLocaliz
    EndIf  

    If lFS011403
        cFS011403B := "Conteúdo Atual: " + cTxtVerd + SuperGetMV("FS_GP14103"  ,.F. ,""  ) + cTxtFim
    Else       
        cFS011403B := cNLocaliz
    EndIf  

    If lFS011404
        cFS011404B := "Conteúdo Atual: " + cTxtVerd + SuperGetMV("FS_GP14104"  ,.F. ,""  ) + cTxtFim
    Else       
        cFS011404B := cNLocaliz
    EndIf  

    If lFS011405
        cFS011405B := "Conteúdo Atual: " + cTxtVerd + SuperGetMV("FS_GP14105"  ,.F. ,""  ) + cTxtFim
    Else       
        cFS011405B := cNLocaliz
    EndIf

    If lFS011406
        cFS011406B := "Conteúdo Atual: " + cTxtVerd + SuperGetMV("FS_GP14106"  ,.F. ,""  ) + cTxtFim
    Else       
        cFS011406B := cNLocaliz
    EndIf
          
    Define  MSDialog oDlgMnt                                                               ;
            Title    "Monitor de Parâmetros SX6 [Atualização de Saldo de Poder Terceiros]" ;
            FROM     aSize[7], aSize[1] TO aSize[6]-0400, aSize[5]-1200                    ;
            PIXEL

        oFwLayer := FwLayer():New()
        oFwLayer:init(oDlgMnt,.F.)

        oFWLayer:addLine( "PAR01"   ,014	,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	,.T.	       ,"PAR01"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	,"<b>"  +  cFS011401A  +"</b>" ,100,.F.,.T.,{||},"PAR01",	)

        oFWLayer:addLine( "PAR02"   ,014	,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	,.T.	       ,"PAR02"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	,"<b>"  +  cFS011402A  +"</b>" ,100,.F.,.T.,{||},"PAR02",	)

        oFWLayer:addLine( "PAR03"   ,014	,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	,.T.	       ,"PAR03"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	,"<b>"  +  cFS011403A  +"</b>" ,100,.F.,.T.,{||},"PAR03",	)

        oFWLayer:addLine( "PAR04"   ,014	,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	,.T.	       ,"PAR04"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	,"<b>"  +  cFS011404A  +"</b>" ,100,.F.,.T.,{||},"PAR04",	)

        oFWLayer:addLine( "PAR05"   ,014	,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	,.T.	       ,"PAR05"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	,"<b>"  +  cFS011405A  +"</b>" ,100,.F.,.T.,{||},"PAR05",	) 

        oFWLayer:addLine( "PAR06"   ,014	,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	,.T.	       ,"PAR06"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	,"<b>"  +  cFS011406A  +"</b>" ,100,.F.,.T.,{||},"PAR06",	) 

        oFWLayer:addLine( "PAR08"   ,016	,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	,.T.	       ,"PAR08"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	,'<b>' + "Ações" + '</b>'      ,100,.F.,.T.,{||},"PAR08",	) 

        oPan1 := oFWLayer:getWinPanel("COL1","LIN1","PAR01"	) 
        oPan2 := oFWLayer:getWinPanel("COL1","LIN1","PAR02"	) 
        oPan3 := oFWLayer:getWinPanel("COL1","LIN1","PAR03"	) 
        oPan4 := oFWLayer:getWinPanel("COL1","LIN1","PAR04"	) 
        oPan5 := oFWLayer:getWinPanel("COL1","LIN1","PAR05"	) 
        oPan6 := oFWLayer:getWinPanel("COL1","LIN1","PAR06"	)
        oPan8 := oFWLayer:getWinPanel("COL1","LIN1","PAR08"	) 

        oSay1 := TSay():New(002, 010, {|| cFS011401B} ,oPan1,"" , , , , , .T.,,, 300, 10, , , , , , .F., , )
        oSay1 := TSay():New(002, 010, {|| cFS011402B} ,oPan2,"" , , , , , .T.,,, 300, 10, , , , , , .F., , )
        oSay1 := TSay():New(002, 010, {|| cFS011403B} ,oPan3,"" , , , , , .T.,,, 300, 10, , , , , , .F., , )
        oSay1 := TSay():New(002, 010, {|| cFS011404B} ,oPan4,"" , , , , , .T.,,, 300, 10, , , , , , .F., , )
        oSay1 := TSay():New(002, 010, {|| cFS011405B} ,oPan5,"" , , , , , .T.,,, 300, 10, , , , , , .F., , )
        oSay1 := TSay():New(002, 010, {|| cFS011406B} ,oPan6,"" , , , , , .T.,,, 300, 10, , , , , , .F., , )
        oSay1 := TSay():New(002, 010, {||           } ,oPan8,"" , , , , , .T.,,, 300, 10, , , , , , .F., , ) 
        
        oBtn := TButton():New( 001,250,"SAIR",oPan8,{|| oDlgMnt:End()} ,037,015,,,,.T.,,"",,,,.F. )

    Activate MSDialog oDlgMnt Centered

Return(.T.)

/*/{Protheus.doc} VldParamB          
            Ajustes de Saldos de Poder de Terceiros            
            Valida dados inseridos no parambox + TES
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      cTESEnt         ,character  ,TES que será usada no msExecAuto MatA920 
            aArqXML         ,array      ,Array com os dados dos arquivos XML
            nTipo           ,numeric    ,Tipo de execução [1-XML / 2-CSV / 3-Ambos]
            nUltRg          ,numeric    ,Quantidade de registros do CSV
@return     lRet            ,logical    ,.T. OK / .F. Falha
@history
/*/
Static Function VldParamB(  cTESEnt  as character ,;
                            aArqXML  as array     ,;
                            nTipo    as numeric   ,;
                            nUltRg   as numeric   ,;
                            cCondPag as character )

    Local cTxtConf  as character
    Local cPastaXML as character
    Local cArqCSV   as character
    Local lRet      as logical
  
    lRet      := .T.
    cPastaXML := Alltrim( aRetParamBox[1] )
    cArqCSV   := Alltrim( aRetParamBox[2] )

    //Valida TES
    dbSelectArea("SF4")
    dbSetOrder(1)
    If dbSeek( xFilial("SF4") + cTESEnt )

        If SF4->F4_CONTERC == "2"

            cTxtConf :=  "TES informanda no Parâmentro FS_GP14101-<b>" + Alltrim(cTESEnt) + "</b>, não controla poder de terceiro."         + CRLF +;
                         "Campo Amz. Terc.? [F4_CONTERC] = '2' "                                                                    + CRLF  + CRLF +;
                         "Confirma execução da Rotina?"  

            lRet := MsgYesNo(cTxtConf)			

        EndIf  

        If lRet .and. SF4->F4_PODER3 <> "R"

            cTxtConf :=  "TES informanda no Parâmentro FS_GP14101-<b>" + Alltrim(cTESEnt) + "</b>, não gera estoque [SB6] "         + CRLF +;
                         "Campo Poder Terc. [F4_PODER3] <> 'R' "                                                            + CRLF  + CRLF +;
                         "Confirma execução da Rotina?"  

            lRet := MsgYesNo(cTxtConf)

        EndIf  

    Else

       MsgStop("TES informanda no Parâmentro FS_GP14101-<b>" + Alltrim(cTESEnt) + "</b>, não localizada no Protheus" + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")
       lRet	:=  .F.

    EndIf  

     //Valida Param 1 [pasta xml]
    If lRet .and. !Empty(cPastaXML)
       
        //VerIficar arquivos existentes para importar	
        aArqXML	:= Directory( cPastaXML + "*.XML" )

        If Empty(aArqXML)

            MsgStop("Não foram localizados arquivos do tipo XML na pasta selecionada " + CRLF + cPastaXML + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")		
            lRet := .F.

        EndIf  

    EndIf  

    //Valida Param 2 [arquivo csv]        
    If lRet .and. !Empty(cArqCSV)
        
        If !File(cArqCSV)

            If cArqCSV <> ""
                MsgStop("O arquivo " + cArqCSV + " não foi encontrado." + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")		
            EndIf  

            lRet := .F.

        Else

            //Quantidade de linhas no Arquivo
            If FT_FUse(cArqCSV) = -1

                MsgStop("Erro na abertura do arquivo :" + cArqCSV, "ATENÇÃO")
                lRet := .F.

            Else

                FT_FGoTop()
                nUltRg := FT_FLastRec() - 1
                FT_FUse()

                //Abertura do arquivo de importacao
                If nUltRg <= 0 

                    MsgStop("O arquivo " + cArqCSV + " não tem o formato válido." + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")
                    lRet := .f.		

                Else

                    If nUltRg > 999999999 

                        MsgStop("Tamanho do Arquivo " + cArqCSV + " excede a capacidade permitida." + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")                        
                        lRet := .f.

                    EndIf  

                EndIf  

            EndIf  

        EndIf  
    
    EndIf  

    //Valida a condição de pagamento
    If lRet .And. Empty(cCondPag)

        MsgStop("Não foi informado no parâmetro FS_GP14106 a condição de pagamento para a geração da Nota Fiscal." + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")
        lRet := .F.
    
    Else 

        dbSelectArea("SE4")
        dbSetOrder(1)//E4_FILIAL+E4_CODIGO
        If !dbSeek( xFilial("SE4") + cCondPag )

            MsgStop("A Condição de Pagamento do parâmetro FS_GP14106 é inválida." + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")
            lRet := .F.
        
        EndIf 

    EndIf

    If lRet
        
        If Empty( aRetParamBox[1] ) .and. !Empty( aRetParamBox[2] ) 

            cTxtConf := "Pasta de Processamento de Arquivos XMLs não informada! " + CRLF + CRLF +;
                        "Confirma execução da rotina apenas para Ajustes do CSV?"

            nTipo := 2
            lRet  := MsgYesNo(cTxtConf)

        ElseIf Empty( aRetParamBox[2] ) .and. !Empty( aRetParamBox[1] )
        
            cTxtConf := "Pasta de Processamento de Arquivos CSVs não informada! " + CRLF + CRLF +;
                        "Confirma execução da rotina apenas para arquivos XMLs ?"

            nTipo := 1
            lRet  := MsgYesNo(cTxtConf)

        ElseIf Empty( aRetParamBox[2] ) .and. Empty( aRetParamBox[1] )

            cTxtConf := "Nenhum dado informado!" + CRLF + CRLF + "Processo abortado"
            lRet := .f.
            msgAlert( cTxtConf )
            
        Else

            cTxtConf := "Pasta de Arquivos XML e Arquivo CSV informados! " + CRLF + CRLF + "Confima execução da rotina para XML e CSV?"
            nTipo := 3                                
            lRet := MsgYesNo(cTxtConf)

        EndIf  
    
    EndIf  

Return( lRet )

/*/{Protheus.doc} fExecuta          
            Ajustes de Saldos de Poder de Terceiros            
            Realiza a execução dos processos solicitados pelo usuário
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      oSay            ,object     ,Objeto para exibição de mensagens em tela
            nTipo           ,numeric    ,Tipo de execução [1-XML / 2-CSV / 3-Ambos]
            cPastaXML       ,character  ,Pasta dos XMLs 
            aArqXML         ,array      ,Dados dos arquivos XMLs que serão executados
            cArqCSV         ,character  ,Arquivos CSV
            cTESEnt         ,character  ,TES que será utilizada no msExecAuto MatA920
            nUltRg          ,numeric    ,Qtd registro do CSV
            cMsgRet         ,character  ,Mensagem do processamento [Referência @]

@return     Nil
@history
/*/
Static Function fExecuta( oSay       as object    ,;
                          nTipo      as numeric   ,;
                          cPastaXML  as character ,;
                          aArqXML    as array     ,;
                          cArqCSV    as character ,;
                          cTESEnt    as character ,;
                          nUltRg     as numeric   ,;
                          cMsgRet    as character ,;
                          cCondPag   as character )

    Local aIteSD2       as array
    Local aCabSF2       as array
    Local aSM0          as array
    Local cGlbQtExec    as character
    Local cGlbQtFalh    as character
    Local cMsgExec      as character
    Local cGlbMsExec    as character
    Local cChvNF        as character
    Local cMsgAux       as character    
    Local cContExec     as character
    Local cStampIni     as character
    Local cTempoTot     as character
    Local cMsgCSV       as character
    Local nIniProc      as character
    Local nFimProc      as character
    Local cXMLSuc       as character
    Local cXMLFal       as character
    Local cExecTot      as character   
    Local cMsgTot       as character
    Local cCSVTot       as character
    Local cCSVSuc       as character
    Local cCSVFal       as character
    Local cDocXML       as character
    Local cSerXML       as character
    Local cSeek         as character
    Local n_Xml         as numeric   
    Local cQtdExec      as numeric
    Local nTempoTot     as numeric
    Local nQtdHr        as numeric 
    Local nQtdSg        as numeric 
    Local nQtdDs        as numeric 
    Local nMaxThread    as numeric
    Local lCtrlExec     as logical
    Local lLib          as logical
    Local lLoadOK       as logical     
    Local lRet          as logical

    lLib        := .F.
    cMsgExec    := ""
    cChvNF      := ""
    cMsgAux     := ""
    cMsgCSV     := ""
    cStampIni   := FWTimeStamp( 2 )
    nIniProc    := Val( FWTimeStamp(4) )
    cTempoTot   := ""
    cXMLSuc     := "00000"
    cXMLFal     := "00000"
    cExecTot    := "00000"
    cExecSuc    := "00000"
    cExecFal    := "00000"
    nQtdHr      := 0
    nQtdSg      := 0
    nQtdDs      := 0
    cMsgTot     := ""
    nMaxThread  := 5
    lCtrlExec   := .T.
    cCSVTot     := "00000"
    cCSVSuc     := "00000"
    cCSVFal     := "00000"
    aSM0        := {}
    cSeek       := ""
    lRet        := .F.
    cDocXML     := ""
    cSerXML     := ""
    lLoadOk     := .F.

    //--------------
    cGlbQtExec  := "nQEx" + __cUserID
    //Atualiza a variável global
    PutGlbValue( cGlbQtExec, "0000" )

    cGlbQtFalh          := "nQFl" + __cUserID
    //Atualiza a variável global
    PutGlbValue( cGlbQtFalh, "0000" )
    //-------------

    SA1->( dbSetOrder(3) )//A1_FILIAL+A1_CGC
    aSM0 := FWLoadSM0()

    //Leitura do XMLs
    If nTipo == 1 .Or. nTipo == 3

        For n_Xml := 1 To Len( aArqXML )

            aIteSD2 := {}
            aCabSF2 := {}
            cMsgAux := ""

            cContExec := Strzero( Val( GetGlbValue( cGlbQtExec ) )    ,5  ,0 )

            oSay:cCaption := "XML Processados: " + Strzero(n_Xml,5,0) + "|msExecAuto em Andamento " + cContExec
            ProcessMessages()

            lLoadOk := LoadXML( aCabSF2                                           ,;
                                aIteSD2                                           ,;
                                Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] ) ,;
                                cTESEnt                                           ,;
                                @cChvNF                                           ,;
                                @cMsgRet                                          ,;
                                aSM0                                              ,;
                                cCondPag                                          ,;
                                @cDocXML                                          ,;
                                @cSerXML                                          )

            If lLoadOK 

                cXMLSuc := Soma1( cXMLSuc )

                lCtrlExec := .T.

                Do While lCtrlExec

                    //Variável Global [controle de Threads]
                    cQtdExec := GetGlbValue( cGlbQtExec ) 

                    If Val( GetGlbValue( cGlbQtExec ) ) < nMaxThread

                        lCtrlExec := .F.

                        cQtdExec := Soma1( cQtdExec )    
                        PutGlbValue( cGlbQtExec,cQtdExec )

                        cGlbMsExec := "c" + __cUserID + Strzero( n_Xml,5,0 )
                        PutGlbValue( cGlbMsExec,"" )

                        cExecTot := Soma1( cExecTot )                                                          
                        
                        //Execução do msExecAuto MatA920 via Starjob                
                        StartJob( "U_F0114111"     ,;
                                    GetEnvServer() ,; 
                                    .F.            ,;                              
                                    aCabSF2        ,;
                                    aIteSD2        ,;
                                    cChvNF         ,;
                                    cGlbQtExec     ,;
                                    cGlbMsExec     ,; 
                                    cGlbQtFalh     ,;                          
                                    cEmpAnt        ,;
                                    cFilAnt        ,;
                                    Alltrim( aArqXML[n_Xml ,1] ),;                                    
                                    cDocXML        ,;
                                    cSerXML        )
                        
                    Else
                        Sleep(2000)          
                    EndIf                      

                EndDo

                Sleep(500)  //Aguarda meio segundo antes da leitura do próximo XML

            Else

                cXMLFal := Soma1( cXMLFal )
                //move para pasta falha erro no XML 
                lRet := MoveXML( Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] ) ,cFalhXML +  Alltrim( aArqXML[n_Xml ,1] ) )
             
            EndIf  

        Next n_Xml

        //Aguarda execução dos ExecAutos em segundo plano antes de continuar    
        Do While !lLib   

            cQtdExec  := GetGlbValue( cGlbQtExec ) 
            cContExec := Strzero( Val( GetGlbValue( cGlbQtExec ) ),5,0 )

            oSay:cCaption := "Aguarde! Gerando Doc. Saída | Restantes: " + cContExec
            ProcessMessages()

            If Val(cQtdExec) == 0

                lLib := .T.
                ClearGlbValue( cGlbQtExec )
                Exit

            EndIf  

            Sleep(1000)//Aguarda 1 segundo antes da próxima verIficação

        EndDo

        //Logs do MsExecAuto
        For n_Xml := 1 to Len( aArqXML )

            cGlbMsExec := "c" + __cUserID + Strzero( n_Xml  ,5  ,0 )
            
            If Empty( GetGlbValue( cGlbMsExec ) )

                //Não executou execauto mover para falha 
                lRet := MoveXML( Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] ) ,cFalhXML +  Alltrim( aArqXML[n_Xml ,1] ) )
               
            Else
                               
                cMsgExec +=  "[F0114110 - " + DtoC( date() ) + "|" + Time() + "] - Arquivo XML: " + Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] ) + CRLF +;
                             "Log de Processamento "                                                                                                  + CRLF +;
                             GetGlbValue( cGlbMsExec )                                                                                                + CRLF 

                               
                If AT(  "FALHA" ,GetGlbValue( cGlbMsExec ) ) > 0
                    lRet:= MoveXML( Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] ) ,cFalhXML +  Alltrim( aArqXML[n_Xml ,1] ) )
                Else                             
                    lRet:= MoveXML( Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] ) ,cSussXML +  Alltrim( aArqXML[n_Xml ,1] ) )
                EndIf  

                cMsgExec += "" + CRLF + CRLF
                
                ClearGlbValue( cGlbMsExec )//Exclui variável global

            EndIf  
           
        Next n_Xml

        If Empty(cMsgExec)
            cMsgExec := "Não ocorreram gerações de Documentos de Saída " + CRLF + "Verifique o Log gerado na Fase 1 " + CRLF 
        EndIf    

        cExecFal := Strzero( Val( GetGlbValue( cGlbQtFalh ) )    ,5  ,0 )
        cExecSuc := Strzero( Val( cExecTot ) - Val( GetGlbValue( cGlbQtFalh ) )  ,5  ,0 )

        ClearGlbValue( cGlbQtFalh ) 

    Else

        cMsgRet := "Não ocorreu leitura de pasta XML " + CRLF + "Pasta não selecionada pelo usuário " + CRLF
        cMsgExec := cMsgRet  

    EndIf  
    
    //Leitura do CSV
    If nTipo == 2 .or. nTipo == 3
    
        oSay:cCaption := "Processando CSVs " 
		ProcessMessages()

        ExecCSV( cArqCSV,nUltRg,oSay,@cMsgCSV,@cCSVTot,@cCSVSuc,@cCSVFal )

    Else
        cMsgCSV := "Não ocorreram Ajustes de Saldos Poder Terceiros " + CRLF + "Arquivo CSV não selecionado pelo usuário " + CRLF
    EndIf      

    nFimProc  := Val( FWTimeStamp(4) )
    nTempoTot := ( nFimProc - nIniProc )

    If nTempoTot > 59

        nQtdHr  := nTempoTot / 60
        nQtdSg  := Mod( nTempoTot,60 )

        If nQtdHr > 24
        
            nQtdDs := nQtdHr / 24
            nQtdHr := Mod(nQtdHr,24)

            cTempoTot :=  Strzero( nQtdDs    ,2  ,0 ) + " Dia(s), "                                          +;
                          Iif( nQtdHr > 0 ,Strzero(  nQtdHr    ,2  ,0 )        + " Hora(s) "       ,""     ) +;
                          Iif( nQtdSg > 0 ,"e " + Strzero(  nQtdSg    ,2  ,0 ) + " Segundo(s) "    ,""     )

        Else

            cTempoTot :=  Strzero( nQtdHr    ,2  ,0 ) + " Hora(s) " +;
                          Iif( nQtdSg > 0 ,"e " + Strzero(  nQtdSg    ,2  ,0 ) + " Segundos "   ,"" )

        EndIf  
        
    Else
        cTempoTot := Strzero( nTempoTot,2,0 ) + " Segundo(s)"
    EndIf  
   
    cMsgRet :=  "[FASE 1 - Leitura do XML] ----------------------------"       + CRLF + CRLF  +;
                iIf( Empty( cMsgRet ) ,"" ,cMsgRet)                                   + CRLF  +;
                "//----------------------------------------------------"       + CRLF + CRLF  +;
                "[FASE 2 - Geração de Documentos de Saída] ----------"         + CRLF + CRLF  +;
                cMsgExec                                                              + CRLF  +;                
                "//----------------------------------------------------"       + CRLF + CRLF  +;
                "[FASE 3 - Leitura CSV | Ajuste de Saldo] -------------"       + CRLF + CRLF  +;
                cMsgCSV                                                               + CRLF  +;
                "//----------------------------------------------------"       + CRLF + CRLF  +;
                "[Métricas] -------------------------------------------"       + CRLF + CRLF  +;
                "Total XML Processados........: " + Strzero( Len( aArqXML ) ,5  ,0 )  + CRLF  +;
                "XML Sucesso..................: " + cXMLSuc                           + CRLF  +;
                "XML Falha....................: " + cXMLFal                           + CRLF  +;
                CRLF +;
                "Total msExecAuto Executados..: " + cExecTot                          + CRLF  +;
                "Doc. Saida Sucesso.........:   " + cExecSuc                          + CRLF  +;
                "Doc. Saida Falha...........:   " + cExecFal                          + CRLF  +;
                CRLF +;
                "Total CSV Processados........: " + cCSVTot                           + CRLF  +;  
                "CSV Sucesso..................: " + cCSVSuc                           + CRLF  +;  
                "CSV Falha....................: " + cCSVFal                           + CRLF  +;  
                CRLF +;
                "Inicio do Processamento......: " + cStampIni                         + CRLF  +;
                "Final do Processamento.......: " + FWTimeStamp( 2 )                  + CRLF  +;
                "Tempo Total de Execução......: " + cTempoTot

Return( Nil )

/*/{Protheus.doc} LoadXML          
            Ajustes de Saldos de Poder de Terceiros            
            Realiza a execução dos processos solicitados pelo usuário
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      aCabSF2     ,array          ,Cabeçalho com dados da NF para o msExecAuto MatA920   (preenchido nesta função)
            aIteSD2     ,array          ,Itens com dados da NF para o msExecAuto MatA920       (preenchido nesta função)
            cArqXML     ,character      ,Nome do Arquivo XML
            cTESEnt     ,chararcter     ,TES que será utilizada no msExecAuto MatA920
            cChvNF      ,character      ,Chave da NF
            cMsgRet     ,character      ,Mensagem do processamento
@return     lRet        ,logical        ,.T.=Sucesso / .F.=Falha na leitura do XML
@history
/*/
Static Function LoadXML( aCabSF2   as array      ,;
                         aIteSD2   as array      ,;
                         cArqXML   as character  ,;
                         cTESEnt   as chararcter ,;
                         cChvNF    as character  ,;
                         cMsgRet   as character  ,;
                         aSM0      as array      ,;
                         cCondPag  as character  ,;
                         cDocXML   as character  ,;
                         cSerXML as character  )
   
    Local cError       as character
    Local cWarning     as character    
    Local cSeqIt       as character
    Local cMsgAux      as character
    Local cCGCXML      as character
    Local cPrdXML      as character
    Local cCodSA1      as character
    Local cLojSA1      as character
    Local cNomSA1      as character
    Local dF2_EMISSAO  as date
    Local nD2_QUANT    as numeric
    Local nD2_VUNIT    as numeric
    Local nD2_TOTAL    as numeric
    Local n_ItNf       as numeric
    Local lRet         as logical
    Local oXml         as object
    Local aValidNF     as array
    Local aLinha       as array

    //Parametro MV_DL216B6 que precisa alterar para 2 caso não esteja

    cError      := ""
    cWarning    := ""
    cCodSA1     := ""
    cLojSA1     := ""
    cNomSA1     := ""
    oXml        := Nil
    dF2_EMISSAO := Ctod("")
    cCGCXML     := ""
    cPrdXML     := ""
    nD2_QUANT   := 0
    nD2_VUNIT   := 0
    nD2_TOTAL   := 0
    n_ItNf      := 0
    cSeqIt      := "00"
    cMsgAux     := ""
    lRet        := .T.
    lCabecOk    := .T.
    lItensOK    := .T.
    aValidNF    := {}
    aLinha      := {}

    cMsgRet +=  CRLF + "[F0114110 - " + DtoC( date() ) + "|" + Time() + "] - Arquivo XML: " +  Alltrim( cArqXML ) + CRLF 
                       
    If File(cArqXML)
       
        // Cria o objeto XML a partir do arquivo
        oXml := XmlParser( MemoRead(cArqXML), "_", @cError, @cWarning )

        If oXml <> Nil                
            
            // 1. Dados do Cabeçalho (Ide)
            If ( oXml:_NFeProc:_NFe:_infNFe:_ide != Nil )

                cDocXML     := StrZero( Val( oXml:_NFeProc:_NFe:_infNFe:_ide:_nNF:Text ),TamSX3("F2_DOC")[01] )
                cSerXML     := PadR( oXml:_NFeProc:_NFe:_infNFe:_ide:_serie:Text ,GetSX3Cache("F2_SERIE" ,"X3_TAMANHO") )
                dF2_EMISSAO := STOD(StrTran(Left(oXml:_NFeProc:_NFe:_infNFe:_ide:_dhEmi:Text, 10), "-", ""))

            Else

                cMsgRet  += "Falha na leitura da TAG - oXml:_NFeProc:_NFe:_infNFe:_ide "+ CRLF  
                lCabecOk := .F.

            EndIf  

            // 2. Dados do Emitente (Emit)
            If ( oXml:_NFeProc:_NFe:_infNFe:_dest != Nil )

                cCGCXML := PadR( oXml:_NFeProc:_NFe:_infNFe:_dest:_CNPJ:Text, GetSX3Cache( "A1_CGC","X3_TAMANHO") )                
                  
                If SA1->( dbSeek( xFilial("SA1") + cCGCXML ) )

                    cCodSA1 := SA1->A1_COD
                    cLojSA1 := SA1->A1_LOJA
                    cNomSA1 := SA1->A1_NOME

                Else

                    cMsgRet += "Cliente não localizado para o CNPJ: " + cCGCXML + CRLF 
                    lCabecOk := .F.

                EndIf  
                
            Else

                cMsgRet += "Falha na leitura da TAG - oXml:_NFeProc:_NFe:_infNFe:_dest " + CRLF  
                lCabecOk := .F.

            EndIf  

            // 3. Chave da NF
            If ( oXml:_NFeProc:_protNFe:_InfProt:_CHNFE != Nil )
                cChvNF := Alltrim( oXml:_NFeProc:_protNFe:_InfProt:_CHNFE:Text)                               
            Else

                cMsgRet += "Falha na leitura da TAG - oXml:_NFeProc:_protNFe:_InfProt:_CHNFE " + CRLF  
                lCabecOk := .F.

            EndIf  

            //Valida se a Nota Fiscal do XML já não foi importada. 
            aValidNF := F141VALNF(cDocXML,cSerXML,cCodSA1,cLojSA1)            
            If !aValidNF[1]

                cMsgRet += "A Nota Fiscal do XML lido já foi gravada no sistema: " + CRLF  
                cMsgRet += "Nota Fiscal do Sistema: " + AllTrim( aValidNF[2] ) + " / " + AllTrim( aValidNF[3] ) + " | Emissão: " + AllTrim( aValidNF[4] )
                lCabecOk := .F.

            EndIf 

            If lCabecOk       
            
                // 3. Dados dos Itens (det) - Exemplo pegando o primeiro item [1]   
                If ( oXml:_NFeProc:_NFe:_infNFe:_det != Nil )

                    If Valtype(oXml:_NFeProc:_NFe:_infNFe:_det) == "A"
                        nQtdItNF := Len(oXml:_NFeProc:_NFe:_infNFe:_det)
                    Else
                        nQtdItNF := 1
                    EndIf

                    SA7->( dbSetOrder(3) ) //A7_FILIAL+A7_CLIENTE+A7_LOJA+A7_CODCLI
                    SB1->( dbSetOrder(1) )//B1_FILIAL+B1_COD

                    For n_ItNf := 1 To nQtdItNF

                        If nQtdItNF == 1
                            oItem := oXml:_NFeProc:_NFe:_infNFe:_det:_prod                        
                        Else
                            oItem := oXml:_NFeProc:_NFe:_infNFe:_det[n_ItNf]:_prod                        
                        EndIf  

                        cPrdXML := PadR( oItem:_cProd:Text, GetSX3Cache( "B1_COD","X3_TAMANHO" ) )

                        cCodSB1 := PadR( oItem:_cProd:Text, GetSX3Cache( "B1_COD","X3_TAMANHO" ) )

                        //Localiza Códido do Produto da NF no Protheus                         
                        If SA7->( dbSeek( xFilial("SA7") + cCodSA1 + cLojSA1 + cPrdXML) ) .Or. SB1->( dbSeek( FWxFilial("SB1") + cCodSB1 ) )  
                        
                            If SB1->B1_MSBLQL <> "1"

                                nD2_QUANT := Val( oItem:_qTrib:Text )
                                nD2_VUNIT := Val( oItem:_vUnCom:Text )
                                nD2_TOTAL := nD2_QUANT * nD2_VUNIT

                                cSeqIt := Soma1( cSeqIt )
                            
                                aLinha := {}           
                                aAdd( aLinha,{"D2_ITEM"  , cSeqIt   , Nil} )
                                aAdd( aLinha,{"D2_COD"   , cCodSB1  , Nil} ) 
                                aAdd( aLinha,{"D2_QUANT" , nD2_QUANT, Nil} )
                                aAdd( aLinha,{"D2_PRCVEN", nD2_VUNIT, Nil} )  
                                aAdd( aLinha,{"D2_TOTAL" , nD2_TOTAL, Nil} )
                                aAdd( aLinha,{"D2_TES"   , cTESEnt  , Nil} )
                                aAdd( aIteSD2,aLinha )
                        
                                cMsgAux +=  "Item: "                + cSeqIt                                                                    + "|"         +;
                                            "Produto NF: "          + Alltrim(cPrdXML)                                                          + "|"         +;
                                            "Produto Protheus: "    + cCodSB1                                                                   + "|"  + CRLF +;
                                            "Quantidade: "          + AllTrim( Transform( nD2_QUANT, GetSX3Cache("C6_QTDVEN","X3_PICTURE") ) )  + "|"         +;
                                            "Valor Unitário: "      + AllTrim( Transform( nD2_VUNIT, GetSX3Cache("C6_PRCVEN","X3_PICTURE") ) )  + "|"         +;
                                            "Valor Total Produto: " + AllTrim( Transform( nD2_TOTAL, GetSX3Cache("C6_VALOR" ,"X3_PICTURE") ) )  + CRLF
                                                        
                            Else

                                lItensOK := .F.  
                                cMsgAux += "[LINHA: " + Strzero( n_ItNf  ,3  ,0 ) + "] Produto Bloqueado na tabela SB1[Cadastro de Produtos] " + CRLF  +;
                                            "Cliente/Loja: " + cCodSA1 +"/" + cLojSA1 + " Produto: " + cPrdXML   

                            EndIf  

                            /* Else

                                lItensOK := .F.  
                                cMsgAux  +=  "[LINHA: " + Strzero( n_ItNf,3,0 ) + "] Produto não localizado  " + CRLF  +;
                                             "Cliente/Loja: " + cCodSA1 +"/" + cLojSA1 + " Produto: " + cPrdXML   

                            EndIf  */

                        Else

                            lItensOK := .F.  
                            cMsgAux += "[LINHA: " + Strzero( n_ItNf,3,0 ) + "] Produto não localizado na tabela na tabela SB1[Cadastro de Produtos] ou na SA7[ Produto x Cliente ] " + CRLF +;
                                       "Cliente/Loja: " + cCodSA1 +"/" + cLojSA1 + " Produto: " + cPrdXML                                  + CRLF
                        
                        EndIf 

                    Next n_ItNf

                    If lItensOK .and. Len( aIteSD2 ) > 0

                        aAdd( aCabSF2,{"F2_TIPO"    , "N"        } )
                        aAdd( aCabSF2,{"F2_DOC"     , cDocXML    } )   
                        aAdd( aCabSF2,{"F2_SERIE"   , cSerXML    } )  
                        aAdd( aCabSF2,{"F2_EMISSAO" , dF2_EMISSAO} )  
                        aAdd( aCabSF2,{"F2_CLIENTE" , cCodSA1    } )   
                        aAdd( aCabSF2,{"F2_LOJA"    , cLojSA1    } )   
                        aAdd( aCabSF2,{"F2_ESPECIE" , "SPED"     } )   
                        aAdd( aCabSF2,{"F2_COND"    , cCondPag   } ) 
                        
                        cMsgRet += "Doc XML: " + cDocXML             + "|" +;
                                   "Série: "   + cSerXML             + "|" +;
                                   "Emissão: " + DtoC( dF2_EMISSAO ) + "|" +;
                                   "Cliente: " + cCodSA1             + "/" +;
                                   "Loja: "    + cLojSA1             + "-" + cNomSA1 + CRLF +;
                                   "---"                                             + CRLF +;
                                   cMsgAux                                           + CRLF      

                    Else 
                        cMsgRet += cMsgAux                                                               
                    EndIf  

                Else

                    lRet    := .F.    
                    cMsgRet += "Falha na leitura da TAG - oXml:_NFeProc:_NFe:_infNFe:_det "    + CRLF  
                                    
                EndIf  

            EndIf      

        Else

            lRet    := .F.
            cMsgRet += "Erro de leitura do XML: " + cError + CRLF  
            
        EndIf  

    Else

        lRet    := .F.
        cMsgRet += "Arquivo XML não encontrado: " + cArqXML + CRLF 

    EndIf  

    lRet := lRet .And. lCabecOk .And. lItensOK

Return( lRet )


/*/{Protheus.doc} F0114111          
            Ajustes de Saldos de Poder de Terceiros            
            Execução do msExecAuto MatA920            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      aCabSF2     ,array     ,Cabeçalho com dados da NF para o msExecAuto MatA920   
            aIteSD2     ,array     ,Itens com dados da NF para o msExecAuto MatA920       
            cVarGlbQ    ,character ,Variável Global controle de Threads em Execução
            cVarGlbM    ,character ,Variável Global controle de mensagens de processamento
            cEmpAtu     ,character ,Empreasa Logada
            cFilAtu     ,character ,Filial Logada 
@return     Nil
@history
/*/
User Function F0114111( aCabSF2   as array     ,;
                        aIteSD2   as array     ,;
                        cChvNfe   as character ,;
                        cVarGlbQ  as character ,;
                        cVarGlbM  as character ,;
                        cVarGlbF  as character ,;                       
                        cEmpAtu   as character ,;
                        cFilAtu   as character ,;
                        cArqXML   as character ,;                        
                        cDocXML   as character ,;
                        cSerXML   as character )

    Local aLogAuto    as array
    Local cGlbQtExec  as character
    Local cGlbMsExec  as character
    Local cGlbQtFalh  as character
    Local cQtdExec    as character
    Local cQtdFalh    as character
    Local cLogTxt     as character
    Local cUserLoc    as character
    Local cSenhLoc    as character
    Local cCtrlErr    as character
    Local bErro	      as codeblock
    Local cDocSF2     as character
    Local n_Aux       as numeric
    Local aRetNF      as array
    Local cSeek       as character

    cLogTxt := ""
    cDocSF2 := ""
    aRetNF  := {}

    Private lMsErroAuto    := .F. // variável que define que o help deve ser gravado no arquivo de log e que as informações estão vindo à partir da rotina automática.
    Private lAutoErrNoFile := .T. // Variavel de Controle do GetAutoGRLog

    cCtrlErr := ""
	bErro := ErrorBlock( {|e| CtrlErro(e,@cCtrlErr)} )  // Controle de erros de execução

    Begin Sequence

        cGlbQtExec := cVarGlbQ
        cGlbMsExec := cVarGlbM
        cGlbQtFalh := cVarGlbF

        //---    
        cUserLoc := GetSrvProfString("FS_RPCUSER","")
        cSenhLoc := GetSrvProfString("FS_RPCPASSWORD","")
    
        //RPCSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
        RpcSetEnv(cEmpAtu, cFilAtu,cUserLoc,cSenhLoc,"FIN")

        cEmpAnt := cEmpAtu
        cFilAnt := cFilAtu
        cNumEmp := cEmpAnt + cFilAnt        
        //--- 

        dbSelectArea("SF2")
        SetFunName("MATA920")

        MSExecAuto({|x,y| MATA920(aCabSF2,aIteSD2)}, aCabSF2,aIteSD2,3) 
        
        If lMsErroAuto

            //Falha
            //Variável Global [controle de Falhas]
            cQtdFalh := GetGlbValue( cGlbQtFalh ) 
            cQtdFalh := Soma1( cQtdFalh )    

            PutGlbValue( cGlbQtFalh,cQtdFalh )//Controle de Falhas

            aLogAuto := GetAutoGRLog()
            cLogTxt  := "FALHA na execução da Rotina Automática - MATA920 " + CRLF + CRLF
        
            //Percorrendo o Log e incrementando o texto
            For n_Aux := 1 To Len(aLogAuto)
                cLogTxt += aLogAuto[n_Aux] + CRLF
            Next n_Aux

            cLogTxt += CRLF + CRLF + "PROCESSO ABORTADO!"

            fErase(NomeAutoLog())               

        Else      
        
            cLogTxt :=  "Documento: "     + aCabSF2[2,2]                       + "|"   + ;
                        "Série: "         + aCabSF2[3,2]                       + "|"   + ;
                        "Emissão: "       + DtoC(dDatabase)                    + "|"   + ;
                        "Cliente: "       + aCabSF2[5,2] + "/" + aCabSF2[6,2]  + CRLF  + ;
                        "Arquivo XML: "   + cArqXML                            + CRLF  + ; 
                        "Documento de Saida gerado com Sucesso"                + CRLF  + ;
                        "//---" 

            cSeek := FWxFilial("SF2")
            cSeek += PadR( aCabSF2[2,2], TamSX3("F2_DOC")[01] )
            cSeek += PadR( aCabSF2[3,2], TamSX3("F2_SERIE")[01] )
            cSeek += PadR( aCabSF2[5,2], TamSX3("F2_CLIENTE")[01] )
            cSeek += PadR( aCabSF2[6,2], TamSX3("F2_LOJA")[01] )

            dbSelectArea("SF2")
            dbSetOrder(1)//F2_FILIAL+F2_DOC+F2_SERIE+F2_CLIENTE+F2_LOJA+F2_FORMUL+F2_TIPO            
            If dbSeek( cSeek )

                Reclock( "SF2",.F. )
                    SF2->F2_XNFSAP  := cDocXML
                    SF2->F2_XSERSAP := cSerXml
                    SF2->F2_CHVNFE  := cChvNfe
                SF2->( msUnLock() ) 

                cSeek := FWxFilial("SF2")
                cSeek += PadR( aCabSF2[2,2], TamSX3("F2_DOC")[01] )
                cSeek += PadR( aCabSF2[3,2], TamSX3("F2_SERIE")[01] )
                cSeek += PadR( aCabSF2[5,2], TamSX3("F2_CLIENTE")[01] )
                cSeek += PadR( aCabSF2[6,2], TamSX3("F2_LOJA")[01] )

                dbSelectArea("SD2")
                dbSetOrder(3)//D2_FILIAL+D2_DOC+D2_SERIE+D2_CLIENTE+D2_LOJA+D2_COD+D2_ITEM
                If dbSeek( cSeek )

                    While SD2->( !Eof() ) .And. AllTrim( SD2->D2_FILIAL ) == xFilial("SD2") ;
                                          .And. AllTrim( SD2->D2_DOC )    == AllTrim( SF2->F2_DOC ) ;
                                          .And. AllTrim( SD2->D2_SERIE )  == AllTrim( SF2->F2_SERIE ) ;
                                          .And. AllTrim( SD2->D2_CLIENTE )== AllTrim( SF2->F2_CLIENTE ) ;
                                          .And. AllTrim( SD2->D2_LOJA )   == AllTrim( SF2->F2_LOJA )

                        
                        Reclock("SD2",.F.)
                            SD2->D2_ORIGLAN := " "
                        MsUnlock()
                    
                        SD2->( dbSkip() )

                    EndDo 

                EndIf 
                
            EndIf 

        EndIf   
       
    End Sequence

    ErrorBlock( bErro )

    If !Empty( cCtrlErr ) //Erro de Execução [Log em console]

        cLogTxt := "FALHA" + CRLF + cCtrlErr

        //Variável Global [controle de Falhas]
        cQtdFalh := GetGlbValue( cGlbQtFalh ) 
        cQtdFalh := Soma1( cQtdFalh )    

        PutGlbValue( cGlbQtFalh,cQtdFalh )   //Controle de Falhas
        
    EndIf   	

    //Variável Global [controle de Threads]
    cQtdExec := GetGlbValue( cGlbQtExec ) 
    cQtdExec := Tira1( cQtdExec )    

    PutGlbValue( cGlbQtExec,cQtdExec )   //Controle de Execuções
    PutGlbValue( cGlbMsExec,cLogTxt )    //Mensagens

Return

/*/{Protheus.doc} ExecCSV          
            Ajustes de Saldos de Poder de Terceiros            
            Leitura do arquivo CSV
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param   

@return     
@history
/*/
Static Function ExecCSV( cArq    as character    ,; 
                         nUltRg  as numeric      ,;
                         oSay	 as object       ,;
                         cMsgCSV as character    ,;
                         cCSVTot as character    ,;
                         cCSVSuc as character    ,;
                         cCSVFal as character )

	Local aCampo 	   as array
	Local aDados 	   as array
	Local cLinha 	   as character
	Local cError  	   as character
	Local cDados	   as character
    Local cF2_DOC      as character
    Local cF2_SERIE    as character
    Local cF2_CLIENTE  as character
    Local cF2_LOJA     as character
    Local cD2_COD      as character
    Local cAliasSB6    as character
    Local cTxtAux      as character
    Local cUTF8        as character
    Local cLogSB6      as character
	Local nTotRg 	   as numeric
	Local nTotRj	   as numeric
	Local nRegLn 	   as numeric	
	Local nUltLn	   as numeric
	Local n_Lin        as numeric	
    Local nNewSaldo    as numeric
    Local oFile		   as object

    cAliasSB6   := GetNextAlias()
    cTxtAux     := ""
    cMsgCSV     := CRLF + "[F0114110 - " + DtoC( date() ) + "|" + Time() + "] - Arquivo CSV: " +  Alltrim( cArq ) + CRLF 
    cError      := ""
    nRegLn 	    := 0
    nTotRg      := 0
    nTotRj      := 0
    cLogSB6     := ""

	oFile := FWFileReader():New(cArq)
	oFile:Open()
	
	//Leitura do Header do Arquivo
	cLinha := oFile:GetLine()
	If Right(cLinha,1) == cSEPARA
		cLinha := Left(cLinha, Len(cLinha) - 1)
	EndIf   

	//Converte para UTF8 
	cUTF8 := DecodeUTF8(cLinha)
	If cUTF8 <> Nil
		cLinha := cUTF8
	EndIf   

	//Remove caracteres (TAB/CR/LF)
	cLinha := StrTran(StrTran(StrTran(AllTrim(cLinha),Chr(9)),Chr(13)),Chr(10))

	//Atruibui o conteudo do Cabecalho
	aCampo := StrTokArr2(cLinha, cSEPARA, .T.)
	
	For n_Lin := 1 To Len(aCampo)
		
		//Retira Aspas do Header
		aCampo[n_Lin] := Upper(AllTrim(StrTran(aCampo[n_Lin],'"')))
				
        aDados := FWSX3Util():GetFieldStruct(aCampo[n_Lin])
        //VerIfica se o campo do Header existe na SX3
        If Empty(aDados) 
            cError += "Campo Inexistente: [" + aCampo[n_Lin] + "]" + CRLF           
        EndIf   

	Next n_Lin

    If Empty( cError )

        //Inicia a Importacao do Arquivo 
        Do While (oFile:hasLine())	 

            nRegLn ++
            nNewSaldo   := 0               
            cDados	    := ""
            cError	    := ""
            cF2_DOC     := ""
            cF2_SERIE   := ""
            cF2_CLIENTE := ""
            cF2_LOJA    := ""
            cD2_COD     := ""                    
                        
            If Mod(nRegLn, 100) == 0
                oSay:cCaption	:= "Registro: " + Strzero(nRegLn,10,0) + "/" + Strzero(nUltRg,10,0)
                ProcessMessages()
            EndIf   
            
            If nRegLn <= nUltLn
                oFile:GetLine()
                Loop
            EndIf  
         
            //Leitura dos campos do Registro
            cLinha := oFile:GetLine()
            If Right(cLinha,1) == cSEPARA
                cLinha := Left(cLinha, Len(cLinha) - 1)
            EndIf  

            //Converte para UTF8 
            cUTF8 := DecodeUTF8(cLinha)
            If cUTF8 <> Nil
                cLinha := cUTF8
            EndIf  

            //Remove caracteres (TAB/CR/LF)
            cLinha := StrTran(StrTran(StrTran(AllTrim(cLinha),Chr(9)),Chr(13)),Chr(10))

            //Atruibui o conteudo do Registro
            aDados := StrTokArr2(cLinha, cSEPARA, .T.)

            If Len(aCampo) == Len(aDados)            

                cF2_DOC     := PadR( aDados[1], GetSX3Cache( "B6_DOC"   ,"X3_TAMANHO" ) )
                cF2_SERIE   := PadR( aDados[2], GetSX3Cache( "B6_SERIE" ,"X3_TAMANHO" ) ) 
                cF2_CLIENTE := PadR( aDados[3], GetSX3Cache( "B6_CLIFOR","X3_TAMANHO" ) ) 
                cF2_LOJA    := PadR( aDados[4], GetSX3Cache( "B6_LOJA"  ,"X3_TAMANHO" ) ) 
                cD2_COD     := Alltrim( aDados[5] )
                nNewSaldo   := Val( aDados[6]  )               

                BeginSQL Alias cAliasSB6

                    SELECT  SB6.R_E_C_N_O_ AS RECSB6

                    FROM    %table:SB6% SB6

                    WHERE   B6_FILIAL       = %xfilial:SB6%
                        AND B6_DOC          = %exp:cF2_DOC%   
                        AND B6_SERIE        = %exp:cF2_SERIE% 
                        AND B6_CLIfOR       = %exp:cF2_CLIENTE%
                        AND B6_LOJA         = %exp:cF2_LOJA%  
                        AND RTRIM(LTRIM(B6_PRODUTO))      = %exp:cD2_COD% 
                        AND SB6.%notdel%

                EndSQL                                                                                                              

                If (cAliasSB6)->( EoF() )
                    cError := "SB6 não localizada para este documento / produto" + CRLF
                Else

                    SB6->( dbGoTo( (cAliasSB6)->RECSB6) )

                    cLogSB6 :=  "[F0114110] - Ajuste Saldo Poder DE Terceiros |" + FWTimeStamp(2) + "|"                 + CRLF +;
                                "Arquivo CSV : " + cArq                                                                 + CRLF +;
                                "Linha : " + Strzero( nRegLn,5,0)                                                       + CRLF +;
                                "//---"                                                                                 + CRLF +;
                                "Saldo Anterior : " + Transform( SB6->B6_SALDO  ,GetSX3Cache("B6_SALDO","X3_PICTURE") ) + CRLF +;
                                "Saldo Atual ...: " + Transform( nNewSaldo      ,GetSX3Cache("B6_SALDO","X3_PICTURE") ) + CRLF + CRLF                            

                    RecLock( "SB6",.F. )
                        SB6->B6_SALDO   := nNewSaldo
                        SB6->B6_XLOGPTR := cLogSB6
                    SB6->( msUnLock() )                  

                EndIf  
            
                (cAliasSB6)->( dbCloseArea() )
                                                                            
            Else                    
                cError := "Falha [ Número inválido de campos: " + cValToChar(Len(aDados)) + " ]" + CRLF
            EndIf  

            cTxtAux := "Linha " + Strzero( nRegLn  ,5  ,0) + " Doc: " + cF2_DOC + "| Série: " + cF2_SERIE + "| Clie/Loja: " + cF2_CLIENTE + "/" + cF2_LOJA + "| Produto: " + cD2_COD + CRLF

            If Empty(cError)

                nTotRg ++
                cMsgCSV += "SUCESSO " + cTxtAux + CRLF

            Else

                nTotRj ++
                cMsgCSV += "FALHA " + cTxtAux + cError + CRLF

            EndIf  

        EndDo

    Else
        cMsgCSV += "FALHA no layout do arquivo CSV " + CRLF + cError + CRLF
    EndIf  
	
    oFile:Close()

    cCSVTot := Strzero( (nTotRg+nTotRj),5,0 )
    cCSVSuc := Strzero( nTotRg         ,5,0 )
    cCSVFal := Strzero( nTotRj         ,5,0 )

Return( .T. )

//--------------------------------
/*/{Protheus.doc} CtrlErro
			Controle de erro
@type       Static function
@author     Alexandre Caetano
@since      16/04/2025
@param      oErroArq, object, Objeto com o erro
@version 	12.1.2410
@project	
/*/
Static Function CtrlErro(oErroArq,cRetErr)

    Local cLogErro as character
	Local nI       as numeric
    
	Default cRetErr	:= ""

    nI        := 2
    cLogErro  := ""

	If oErroArq:GenCode > 0
		cLogErro := '(' + Alltrim(Str(oErroArq:GenCode)) + ') : ' + AllTrim(oErroArq:Description) + " | "
	EndIf    

	Do While (!Empty(ProcName(nI)))
		cLogErro += Trim(ProcName(nI)) + "(" + Alltrim(Str(ProcLine(nI))) + ") | " 
		nI ++
	EndDo   

	If Intransact()
		cLogErro += "Transacao desarmada | "
		Disarmtransaction()
	EndIf  

	cRetErr	:= cLogErro

    BREAK

Return
//--------------------------------

/*/{Protheus.doc} MoveXML
			Move arquivo para a pasta correta após a execução
@type       Static function
@author     Alexandre Caetano
@since      03/06/2026
@param      oErroArq, object, Objeto com o erro
@version 	12.1.2410
@project	
/*/
Static Function MoveXML(cOrigem ,cDestino)

    Local lSuccess := .F.

    // 1. Valida se o arquivo físico de origem realmente existe usando a função nativa File()
    If File(cOrigem)
        
        // 2. Tenta mover/renomear o arquivo diretamente no servidor.
        If FRename(cOrigem, cDestino) == 0 // Retorno 0 signIfica sucesso no AdvPL            
            lSuccess := .T.
        EndIf  

    EndIf  

Return( lSuccess )

/*/{Protheus.doc} F141VALNF
    Função para validar se a Nota Fiscal importada já não foi lida
    @type  Static Function
    @author Denis Rodrigues
    @since 03/07/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example (examples)
    @see (links_or_references)
/*/
Static Function F141VALNF(cDocXML,cSerXML,cCodSA1,cLojSA1)

    Local aRet    := {.T.,"","",""}
    Local cAliasT := ""
    Local cQuery  := ""

    cAliasT := GetNextAlias()
    cQuery := " SELECT F2_DOC,"
	cQuery += "        F2_SERIE,"
	cQuery += "        F2_EMISSAO"
    cQuery += " FROM " + RetSQLName("SF2")
    cQuery += " WHERE F2_DOC     = '" + cDocXML + "'"
    cQuery += "   AND F2_SERIE   = '" + cSerXML + "'"
    cQuery += "   AND F2_CLIENTE = '" + cCodSA1 + "'"
    cQuery += "   AND F2_LOJA    = '" + cLojSA1 + "'"
    cQuery += "   AND D_E_L_E_T_ = ''"

    cQuery := ChangeQuery( cQuery )
	dbUseArea( .T.,"TOPCONN",TcGenQry(,,cQuery),cAliasT,.F.,.T. )
	
	While ( cAliasT )->( !Eof() )

        aRet := { .F.,;
                  ( cAliasT )->F2_DOC,; 
                  ( cAliasT )->F2_SERIE,; 
                  DtoC(StoD(( cAliasT )->F2_EMISSAO)) }

        ( cAliasT )->( dbSkip() )	

	EndDo
	
	( cAliasT )->( dbCloseArea() )

Return(aRet)
